# ============================================================
# file: src/causal/dae/constrained_components.jl
# purpose: Higher-order generator models with quasi-steady-state
#          (algebraic) stator equations and dynamic flux linkages.
# milestone: M4
#
# Physical context
# ----------------
# Classical (2nd-order) models treat the internal EMF E′ as constant.
# Higher-order models add differential equations for flux linkages:
#
#   Flux decay model (3-state: δ, ω, E_q′)
#     - Only d-axis transient EMF E_q′ varies.
#     - Captures terminal voltage variation; adequate for governor studies.
#
#   4th-order round-rotor model (4-state: δ, ω, E_q′, E_d′)
#     - Both d- and q-axis transient EMFs vary.
#     - Includes sub-transient effects approximately through Xd′, Xq′.
#     - Adequate for AVR and PSS studies.
#
# Both models use the quasi-steady-state (QSS) stator assumption:
#   dψ/dt ≈ 0 in the stator voltage equations (transformer EMF neglected).
#   Valid for frequencies below ~5 Hz (power system electromechanical range).
#
# SMIB network equations are embedded algebraically.
#
# Reference:
#   Kundur (1994) §5.2, §5.3
#   Milano (2010) §4.3
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  FluxDecayGenerator  — 3-state model (δ, ω, E_q′)                 #
# ------------------------------------------------------------------ #
"""
    FluxDecayGenerator

Flux decay generator model: 3 ODE states (δ, ω, E_q′) plus algebraic
stator + network equations for an SMIB network.

The quasi-steady-state stator equations relate the d- and q-axis currents
to the terminal voltage via the internal transient EMF E_q′:
```
Vd = −Xq · Iq                  [stator, round rotor: Xd′ ≈ Xq′, E_d′=0]
Vq =  Xd′· Id + E_q′           [stator]
Vd =  V_inf · sin(δ) − X_e · Iq   [network KVL, d-axis]
Vq =  V_inf · cos(δ) + X_e · Id   [network KVL, q-axis]
```

Solving gives:
```
Id = (E_q′ − V_inf·cos δ) / (Xd′ + X_e)
Iq = V_inf·sin δ / (Xq + X_e)
Pe = Vd·Id + Vq·Iq  (simplified: E_q′·Iq − (Xq−Xd′)·Id·Iq)
```

**State equations**
```
dδ/dt         = ω₀·ω
(2H)·dω/dt    = Pm − Pe − D·ω
T_d0′·dE_q′/dt = Efd − E_q′ − (Xd − Xd′)·Id
```

**Parameters**
- `H`     : Inertia constant [s]  (default 5.0)
- `D_damp`: Damping coefficient [pu]  (default 0.1)
- `Pm`    : Mechanical power [pu]  (default 0.8)
- `Xd`    : d-axis synchronous reactance [pu]  (default 1.8)
- `X_dp`  : d-axis transient reactance [pu]  (default 0.25)
- `Xq`    : q-axis synchronous reactance [pu]  (default 1.7)
- `X_e`   : External reactance [pu]  (default 0.1)
- `T_d0p` : d-axis open-circuit transient time constant [s]  (default 8.0)
- `Efd`   : Field voltage [pu]  (default 1.05; set = E_q0 for equilibrium)
- `V_inf` : Infinite-bus voltage [pu]  (default 1.0)
- `omega_0`: Synchronous speed [rad/s]  (default 2π×50)

**States**: `omega(t)`, `delta(t)`, `E_qp(t)` — speed, angle, q-axis EMF
**Algebraic**: `Id(t)`, `Iq(t)`, `Pe(t)` — currents and power

**Initialization**
At equilibrium (ω=0, dE_q′/dt=0):
1. Choose δ₀ numerically (Pe(δ₀) = Pm with salient-pole equation).
2. Id₀ = (E_q′₀ − V_inf·cos δ₀) / (Xd′+X_e)
3. E_q′₀ satisfies Efd = E_q′₀ + (Xd−Xd′)·Id₀
4. Set Efd = Efd₀ (consistent with IC).
"""
@mtkmodel FluxDecayGenerator begin
    @parameters begin
        H       = 5.0,   [description = "Inertia constant [s]"]
        D_damp  = 0.1,   [description = "Damping coefficient [pu]"]
        Pm      = 0.8,   [description = "Mechanical power [pu]"]
        Xd      = 1.8,   [description = "d-axis synchronous reactance [pu]"]
        X_dp    = 0.25,  [description = "d-axis transient reactance [pu]"]
        Xq      = 1.7,   [description = "q-axis synchronous reactance [pu]"]
        X_e     = 0.1,   [description = "External reactance [pu]"]
        T_d0p   = 8.0,   [description = "d-axis open-circuit transient time constant [s]"]
        Efd     = 1.05,  [description = "Field voltage [pu]"]
        V_inf   = 1.0,   [description = "Infinite-bus voltage [pu]"]
        omega_0 = 314.159265358979, [description = "Synchronous speed [rad/s]"]
    end
    @variables begin
        omega(t) = 0.0,  [description = "Per-unit speed deviation [pu]"]
        delta(t) = 0.0,  [description = "Rotor angle [rad]"]
        E_qp(t)  = 1.05, [description = "d-axis transient EMF E_q′ [pu]"]
        Id(t),            [description = "d-axis current [pu] — algebraic"]
        Iq(t),            [description = "q-axis current [pu] — algebraic"]
        Pe(t),            [description = "Electrical power [pu] — algebraic"]
    end
    @equations begin
        # Stator + network algebraic equations (QSS assumption)
        Id ~ (E_qp - V_inf * cos(delta)) / (X_dp + X_e)
        Iq ~ V_inf * sin(delta) / (Xq + X_e)
        # Electrical power (salient-pole formula)
        Pe ~ E_qp * Iq - (Xq - X_dp) * Id * Iq
        # Flux decay differential equation
        T_d0p * D(E_qp) ~ Efd - E_qp - (Xd - X_dp) * Id
        # Swing equation
        D(omega) ~ (Pm - Pe - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
    end
end


# ------------------------------------------------------------------ #
#  RoundRotorGenerator  — 4th-order model (δ, ω, E_q′, E_d′)        #
# ------------------------------------------------------------------ #
"""
    RoundRotorGenerator

4th-order round-rotor generator with quasi-steady-state stator equations.
Adds the q-axis transient EMF E_d′ (sometimes called E_q in alternative
conventions) to the 3-state flux decay model.

**Additional state equation** (q-axis flux decay):
```
T_q0′·dE_d′/dt = −E_d′ + (Xq − Xq′)·Iq
```

**Algebraic stator equations** (QSS, Ra = 0):
```
Vd = −Xq′·Iq + E_d′
Vq =  Xd′·Id + E_q′     (sign: Vq = E_q′ - Xd′·Id in generator convention)
```

With SMIB network:
```
Id = (E_q′ − V_inf·cos δ) / (Xd′ + X_e)
Iq = (E_d′ + V_inf·sin δ) / (Xq′ + X_e)
Pe = Vd·Id + Vq·Iq
```

**Parameters** (in addition to FluxDecayGenerator)
- `X_qp`  : q-axis transient reactance [pu]  (default 0.25; = X_dp for round rotor)
- `T_q0p` : q-axis open-circuit transient time constant [s]  (default 1.0)

**States**: `omega(t)`, `delta(t)`, `E_qp(t)`, `E_dp(t)`
**Algebraic**: `Id(t)`, `Iq(t)`, `Pe(t)`

**Initialization**
At equilibrium (ω=0, steady state):
1. Solve δ₀ such that Pe = Pm.
2. Iq₀ = (V_inf·sin δ₀) / (Xq + X_e)  [using synchronous Xq at ss]
3. E_q′₀ = V_inf·cos δ₀ + (Xd′+X_e)·Id₀  (with Id₀ from d-axis balance)
4. E_d′₀ = 0  (for round rotor at steady state; non-zero for salient pole)
5. Efd₀ = E_q′₀ + (Xd−Xd′)·Id₀
"""
@mtkmodel RoundRotorGenerator begin
    @parameters begin
        H       = 5.0,   [description = "Inertia constant [s]"]
        D_damp  = 0.1,   [description = "Damping coefficient [pu]"]
        Pm      = 0.8,   [description = "Mechanical power [pu]"]
        Xd      = 1.8,   [description = "d-axis synchronous reactance [pu]"]
        X_dp    = 0.25,  [description = "d-axis transient reactance [pu]"]
        Xq      = 1.7,   [description = "q-axis synchronous reactance [pu]"]
        X_qp    = 0.25,  [description = "q-axis transient reactance [pu]"]
        X_e     = 0.1,   [description = "External reactance [pu]"]
        T_d0p   = 8.0,   [description = "d-axis open-circuit transient time constant [s]"]
        T_q0p   = 1.0,   [description = "q-axis open-circuit transient time constant [s]"]
        Efd     = 1.05,  [description = "Field voltage [pu]"]
        V_inf   = 1.0,   [description = "Infinite-bus voltage [pu]"]
        omega_0 = 314.159265358979, [description = "Synchronous speed [rad/s]"]
    end
    @variables begin
        omega(t) = 0.0,  [description = "Per-unit speed deviation [pu]"]
        delta(t) = 0.0,  [description = "Rotor angle [rad]"]
        E_qp(t)  = 1.05, [description = "d-axis transient EMF E_q′ [pu]"]
        E_dp(t)  = 0.0,  [description = "q-axis transient EMF E_d′ [pu]"]
        Id(t),            [description = "d-axis current [pu] — algebraic"]
        Iq(t),            [description = "q-axis current [pu] — algebraic"]
        Pe(t),            [description = "Electrical power [pu] — algebraic"]
    end
    @equations begin
        # Stator + network algebraic (QSS, Ra = 0)
        Id ~ (E_qp - V_inf * cos(delta)) / (X_dp + X_e)
        Iq ~ (E_dp + V_inf * sin(delta)) / (X_qp + X_e)
        # Power output: Vd·Id + Vq·Iq = (E_d′ − Xq′·Iq)·Id + (E_q′ − Xd′·Id)·Iq
        Pe ~ (E_dp - X_qp * Iq) * Id + (E_qp - X_dp * Id) * Iq
        # d-axis flux decay
        T_d0p * D(E_qp) ~ Efd - E_qp - (Xd  - X_dp) * Id
        # q-axis flux decay
        T_q0p * D(E_dp) ~      -E_dp + (Xq  - X_qp) * Iq
        # Swing equation
        D(omega) ~ (Pm - Pe - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
    end
end
