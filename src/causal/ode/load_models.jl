# ============================================================
# file: src/causal/ode/load_models.jl
# purpose: Causal ODE/algebraic load models (Path A).
#
# Physical context
# ----------------
# Load models capture how the aggregate demand for active (P) and
# reactive (Q) power varies with bus voltage magnitude V and
# frequency deviation df = (f - f0)/f0 [pu].
#
# Implemented models
# ------------------
#   ZIPLoad               — static ZIP (constant-Z/I/P) load
#   FrequencyDependentLoad — static load with frequency sensitivity
#   DynamicLoad           — first-order dynamic recovery load
#
# Sign convention: P > 0 and Q > 0 means power consumed by the load
# (sink convention).  Injection into the bus = -P, -Q.
#
# Reference:
#   Kundur (1994) §7.1 (load modelling)
#   IEEE Std 1110-2002; WECC load model documentation
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  ZIPLoad — constant impedance / current / power                    #
# ------------------------------------------------------------------ #
"""
    ZIPLoad

Static ZIP load model: constant-Impedance (Z), constant-Current (I),
and constant-Power (P) components in parallel.

**Active and reactive power** as functions of voltage magnitude V [pu]:
```
P = P0 · (Zp·V² + Ip·V + Pp)
Q = Q0 · (Zq·V² + Iq·V + Pq)
```

The coefficients must satisfy `Zp + Ip + Pp = 1` and `Zq + Iq + Pq = 1`
for the model to equal P0/Q0 at nominal voltage V = 1 pu.

**Parameters**
- `P0`  : Nominal active power consumption [pu]  (default 1.0)
- `Q0`  : Nominal reactive power consumption [pu]  (default 0.3)
- `Zp`  : Active constant-impedance fraction [-]  (default 0.0)
- `Ip`  : Active constant-current fraction [-]  (default 0.0)
- `Pp`  : Active constant-power fraction [-]  (default 1.0; pure constant-P)
- `Zq`  : Reactive constant-impedance fraction [-]  (default 0.0)
- `Iq`  : Reactive constant-current fraction [-]  (default 0.0)
- `Pq`  : Reactive constant-power fraction [-]  (default 1.0; pure constant-Q)
- `V`   : Bus voltage magnitude [pu]  (constant input parameter; default 1.0)

**Observed / output**
- `P(t)` : Active power consumption [pu]
- `Q(t)` : Reactive power consumption [pu]

**Initialization**
Purely algebraic (no states).  At nominal V=1: `P = P0`, `Q = Q0`.

**Note** For bus injection (negative-load convention) use `P_inj = -P`,
`Q_inj = -Q`.  The acausal `ConstantPQLoad` in `src/acausal/components/load.jl`
handles the sign automatically via `BusPin` connections.
"""
@mtkmodel ZIPLoad begin
    @parameters begin
        P0 = 1.0,  [description = "Nominal active power [pu]"]
        Q0 = 0.3,  [description = "Nominal reactive power [pu]"]
        Zp = 0.0,  [description = "Active constant-impedance fraction [-]"]
        Ip = 0.0,  [description = "Active constant-current fraction [-]"]
        Pp = 1.0,  [description = "Active constant-power fraction [-]"]
        Zq = 0.0,  [description = "Reactive constant-impedance fraction [-]"]
        Iq = 0.0,  [description = "Reactive constant-current fraction [-]"]
        Pq = 1.0,  [description = "Reactive constant-power fraction [-]"]
        V  = 1.0,  [description = "Bus voltage magnitude [pu] — constant input parameter"]
    end
    @variables begin
        P(t),  [description = "Active power consumption [pu] — algebraic, no IC"]
        Q(t),  [description = "Reactive power consumption [pu] — algebraic, no IC"]
    end
    @equations begin
        P ~ P0 * (Zp * V^2 + Ip * V + Pp)
        Q ~ Q0 * (Zq * V^2 + Iq * V + Pq)
    end
end


# ------------------------------------------------------------------ #
#  FrequencyDependentLoad                                             #
# ------------------------------------------------------------------ #
"""
    FrequencyDependentLoad

Static load with linear voltage and frequency sensitivity.

Extends the constant-power model with frequency and voltage dependence:
```
P = P0 · (1 + kpf·df + kpv·(V − 1))
Q = Q0 · (1 + kqf·df + kqv·(V − 1))
```
where `df = Δf/f₀` is the per-unit frequency deviation and `V` is the
bus voltage magnitude in pu.

**Parameters**
- `P0`  : Nominal active power [pu]  (default 1.0)
- `Q0`  : Nominal reactive power [pu]  (default 0.3)
- `kpf` : Active power frequency sensitivity [pu/pu]  (default 1.0)
          Typical range 0.5–3.0; 1.0 = pure linear frequency dependence.
- `kqf` : Reactive power frequency sensitivity [pu/pu]  (default −0.3)
          Negative: capacitive behaviour reduces Q when frequency rises.
- `kpv` : Active power voltage sensitivity [pu/pu]  (default 0.0)
- `kqv` : Reactive power voltage sensitivity [pu/pu]  (default 2.0)
          Positive: Q increases with voltage (inductive load).
- `df`  : Per-unit frequency deviation [pu]  (constant input; default 0.0)
- `V`   : Bus voltage magnitude [pu]  (constant input; default 1.0)

**Observed / output**
- `P(t)` : Active power consumption [pu]
- `Q(t)` : Reactive power consumption [pu]

**Initialization**
Purely algebraic.  At nominal (V=1, df=0): `P = P0`, `Q = Q0`.
"""
@mtkmodel FrequencyDependentLoad begin
    @parameters begin
        P0  = 1.0,   [description = "Nominal active power [pu]"]
        Q0  = 0.3,   [description = "Nominal reactive power [pu]"]
        kpf = 1.0,   [description = "Active power frequency sensitivity [pu/pu]"]
        kqf = -0.3,  [description = "Reactive power frequency sensitivity [pu/pu]"]
        kpv = 0.0,   [description = "Active power voltage sensitivity [pu/pu]"]
        kqv = 2.0,   [description = "Reactive power voltage sensitivity [pu/pu]"]
        df  = 0.0,   [description = "Per-unit frequency deviation [pu] — constant input parameter"]
        V   = 1.0,   [description = "Bus voltage magnitude [pu] — constant input parameter"]
    end
    @variables begin
        P(t),  [description = "Active power consumption [pu] — algebraic, no IC"]
        Q(t),  [description = "Reactive power consumption [pu] — algebraic, no IC"]
    end
    @equations begin
        P ~ P0 * (1 + kpf * df + kpv * (V - 1))
        Q ~ Q0 * (1 + kqf * df + kqv * (V - 1))
    end
end


# ------------------------------------------------------------------ #
#  DynamicLoad — first-order transient recovery                      #
# ------------------------------------------------------------------ #
"""
    DynamicLoad

First-order dynamic load with transient power recovery.

Models aggregate load behaviour where the instantaneous response to a
voltage step is larger than the steady-state response.  A common
representation for induction motor and thermostatically controlled loads
(Kundur 1994 §7.1.3):

**State equations**
```
T_p · ẋ_p = P_s(V) − x_p           [active power recovery state]
T_q · ẋ_q = Q_s(V) − x_q           [reactive power recovery state]
P  = x_p + (P_t(V) − P_s(V))       [total active power]
Q  = x_q + (Q_t(V) − Q_s(V))       [total reactive power]
```
where:
```
P_s(V) = P0 · V^alpha_s             [steady-state active power]
P_t(V) = P0 · V^alpha_t             [transient active power]
Q_s(V) = Q0 · V^beta_s              [steady-state reactive power]
Q_t(V) = Q0 · V^beta_t              [transient reactive power]
```

At V=1: `P_s=P0, P_t=P0` → `P=P0`, so steady state equals nominal.

**Parameters**
- `P0`      : Nominal active power [pu]  (default 1.0)
- `Q0`      : Nominal reactive power [pu]  (default 0.3)
- `T_p`     : Active power recovery time constant [s]  (default 60.0)
- `T_q`     : Reactive power recovery time constant [s]  (default 60.0)
- `alpha_s` : Steady-state active voltage exponent [-]  (default 2.0 = const-Z)
- `alpha_t` : Transient active voltage exponent [-]  (default 2.0 = const-Z)
- `beta_s`  : Steady-state reactive voltage exponent [-]  (default 2.0 = const-Z)
- `beta_t`  : Transient reactive voltage exponent [-]  (default 2.0 = const-Z)
- `V`       : Bus voltage magnitude [pu]  (constant input parameter; default 1.0)

**States**
- `x_p(t)` : Active power recovery state [pu]  (IC = P0 for equilibrium)
- `x_q(t)` : Reactive power recovery state [pu]  (IC = Q0 for equilibrium)

**Observed / output**
- `P(t)` : Total active power consumption [pu]
- `Q(t)` : Total reactive power consumption [pu]

**Initialization**
At equilibrium (V=1): `x_p_ss = P0`, `x_q_ss = Q0`.

**Limitation** V is a constant parameter here (Path A open-loop).
Coupling to a dynamic bus voltage requires the DAE formulation in
`src/causal/dae/`.
"""
@mtkmodel DynamicLoad begin
    @parameters begin
        P0      = 1.0,   [description = "Nominal active power [pu]"]
        Q0      = 0.3,   [description = "Nominal reactive power [pu]"]
        T_p     = 60.0,  [description = "Active power recovery time constant [s]"]
        T_q     = 60.0,  [description = "Reactive power recovery time constant [s]"]
        alpha_s = 2.0,   [description = "Steady-state active voltage exponent [-]"]
        alpha_t = 2.0,   [description = "Transient active voltage exponent [-]"]
        beta_s  = 2.0,   [description = "Steady-state reactive voltage exponent [-]"]
        beta_t  = 2.0,   [description = "Transient reactive voltage exponent [-]"]
        V       = 1.0,   [description = "Bus voltage magnitude [pu] — constant input parameter"]
    end
    @variables begin
        x_p(t) = 1.0, [description = "Active power recovery state [pu]"]
        x_q(t) = 0.3, [description = "Reactive power recovery state [pu]"]
        Ps(t),         [description = "Steady-state active power [pu] — algebraic"]
        Pt(t),         [description = "Transient active power [pu] — algebraic"]
        Qs(t),         [description = "Steady-state reactive power [pu] — algebraic"]
        Qt(t),         [description = "Transient reactive power [pu] — algebraic"]
        P(t),          [description = "Total active power consumption [pu] — algebraic"]
        Q(t),          [description = "Total reactive power consumption [pu] — algebraic"]
    end
    @equations begin
        # Voltage-dependent steady-state and transient demands
        Ps ~ P0 * V^alpha_s
        Pt ~ P0 * V^alpha_t
        Qs ~ Q0 * V^beta_s
        Qt ~ Q0 * V^beta_t
        # Recovery dynamics: state tracks steady-state demand
        T_p * D(x_p) ~ Ps - x_p
        T_q * D(x_q) ~ Qs - x_q
        # Total load = recovery state + transient deviation from steady-state
        P ~ x_p + (Pt - Ps)
        Q ~ x_q + (Qt - Qs)
    end
end
