# ============================================================
# file: src/causal/dae/generator_network_dae.jl
# purpose: SMIB DAE models combining the swing equation with
#          algebraic network equations for the external circuit.
# milestone: M4
#
# Physical context
# ----------------
# In a single-machine-infinite-bus (SMIB) network, the generator
# terminal is connected to the infinite bus through a reactance
# X_e (transformer + line).  The electrical power is determined
# by the network algebraic equation, making the overall system a
# DAE (differential-algebraic equation):
#
#   ODE part  : swing equation for δ, ω
#   Algebraic : Pe = f(δ, V, E') via network admittance
#
# Two models are provided:
#   SMIBClassicalDAE   — constant-flux classical model (Pe algebraic)
#   SMIBVoltageRegDAE  — classical + constant Efd excitation (same DAE
#                        structure, but Pe uses a slightly different form)
#
# Reference:
#   Kundur (1994) §5.2, §11.1
#   Anderson & Fouad (2003) §6.1
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  SMIBClassicalDAE  — 2-state, Pe algebraic                         #
# ------------------------------------------------------------------ #
"""
    SMIBClassicalDAE

Classical SMIB DAE: 2-state swing equation with the network algebraic
equation for Pe, parameterized by the total reactance X_e (from
generator terminal to infinite bus, including transformer and line).

**Equations**
```
dδ/dt = ω₀·ω
(2H)·dω/dt = Pm − Pe − D·ω
Pe = (E′·V_inf / (X_d′ + X_e))·sin(δ)     [algebraic network]
```

**Parameters**
- `H`       : Inertia constant [s]  (default 5.0)
- `D_damp`  : Damping coefficient [pu/pu]  (default 0.1)
- `Pm`      : Mechanical power [pu]  (default 0.8)
- `E_prime` : Generator internal voltage [pu]  (default 1.05)
- `X_dp`    : d-axis transient reactance [pu]  (default 0.25)
- `X_e`     : External reactance (Xline + Xtransformer) [pu]  (default 0.1)
- `V_inf`   : Infinite-bus voltage [pu]  (default 1.0)
- `omega_0` : Synchronous speed [rad/s]  (default 2π×50)

**States**
- `omega(t)` : Per-unit speed deviation [pu]
- `delta(t)` : Rotor angle [rad]

**Algebraic**
- `Pe(t)` : Electrical power output [pu]

**Initialization**
At equilibrium: ω=0, δ₀ = arcsin(Pm·(X_dp+X_e)/(E′·V_inf)).
Helper: `smib_dae_equilibrium_angle(Pm, E_prime, V_inf, X_dp, X_e)`.
"""
@mtkmodel SMIBClassicalDAE begin
    @parameters begin
        H       = 5.0,   [description = "Inertia constant [s]"]
        D_damp  = 0.1,   [description = "Damping coefficient [pu/pu]"]
        Pm      = 0.8,   [description = "Mechanical power [pu]"]
        E_prime = 1.05,  [description = "Generator internal voltage [pu]"]
        X_dp    = 0.25,  [description = "d-axis transient reactance [pu]"]
        X_e     = 0.1,   [description = "External reactance (line + transformer) [pu]"]
        V_inf   = 1.0,   [description = "Infinite-bus voltage [pu]"]
        omega_0 = 314.159265358979, [description = "Synchronous speed [rad/s]"]
    end
    @variables begin
        omega(t) = 0.0, [description = "Per-unit speed deviation [pu]"]
        delta(t) = 0.0, [description = "Rotor angle [rad]"]
        Pe(t),           [description = "Electrical power [pu] — algebraic, no IC"]
    end
    @equations begin
        # Algebraic network equation: Pe from SMIB power flow
        Pe ~ (E_prime * V_inf / (X_dp + X_e)) * sin(delta)
        # Swing equation ODE
        D(omega) ~ (Pm - Pe - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
    end
end


# ------------------------------------------------------------------ #
#  Helper: equilibrium angle for SMIBClassicalDAE                    #
# ------------------------------------------------------------------ #
"""
    smib_dae_equilibrium_angle(Pm, E_prime, V_inf, X_dp, X_e) -> Float64

Compute the equilibrium rotor angle δ₀ [rad] for the SMIB classical DAE model.

```
δ₀ = arcsin(Pm · (X_dp + X_e) / (E_prime · V_inf))
```

Returns `NaN` if the argument of arcsin exceeds 1 (operating point unstable).

# Example
```julia
delta0 = smib_dae_equilibrium_angle(0.8, 1.05, 1.0, 0.25, 0.1)  # ≈ 0.279 rad
```
"""
function smib_dae_equilibrium_angle(Pm::Real, E_prime::Real, V_inf::Real,
                                     X_dp::Real, X_e::Real)::Float64
    ratio = Pm * (X_dp + X_e) / (E_prime * V_inf)
    if abs(ratio) > 1.0
        @warn "SMIB operating point unstable (ratio=$(ratio) > 1). " *
              "Pm=$Pm, E'=$E_prime, V_inf=$V_inf, X_dp=$X_dp, X_e=$X_e"
        return NaN
    end
    return asin(ratio)
end


# ------------------------------------------------------------------ #
#  SMIBFluxDecayDAE  — 3-state, E_q′ dynamic, Pe algebraic          #
# ------------------------------------------------------------------ #
"""
    SMIBFluxDecayDAE

SMIB DAE with flux decay: 3 ODE states (δ, ω, E_q′) and algebraic network
power.  The d-axis transient EMF E_q′ decays with time constant T_d0′ when
Efd (field voltage) is not exactly equal to the no-load E_q′.

**Equations**
```
dδ/dt     = ω₀·ω
(2H)·dω/dt = Pm − Pe − D·ω
T_d0′·dE_q′/dt = Efd − E_q′ − (Xd − X_d′)·Id

Id = (E_q′ − V_inf·cos δ) / (X_d′ + X_e)     [d-axis stator+network]
Pe = E_q′·(V_inf·sin δ) / (X_d′ + X_e) +
     (X_d′ − Xq)·V_inf²·sin(2δ) / (2·(X_d′+X_e)·(Xq+X_e))   [salient pole correction]
```
For round rotor (Xd′ ≈ Xq), the salient-pole term vanishes:
```
Pe = E_q′·V_inf·sin δ / (X_d′ + X_e)
```

**Parameters** (in addition to `SMIBClassicalDAE`)
- `Xd`    : d-axis synchronous reactance [pu]  (default 1.8)
- `Xq`    : q-axis synchronous reactance [pu]  (default 1.7; set = X_dp for round rotor)
- `T_d0p` : d-axis open-circuit transient time constant [s]  (default 8.0)
- `Efd`   : Field voltage [pu]  (default 1.05; match E_prime at no load)

**States**
- `omega(t)`, `delta(t)`, `E_qp(t)` : Speed deviation, rotor angle, d-axis EMF

**Algebraic**
- `Id(t)` : d-axis current [pu]
- `Pe(t)` : Electrical power [pu]

**Initialization**
At equilibrium (ω=0, dE_q′/dt=0):
- δ₀: solve Pe=Pm numerically (depends on salient-pole term)
- E_q′₀ = V_inf·cos(δ₀) + (X_d′+X_e)·Id₀
- Efd₀ = E_q′₀ + (Xd−X_d′)·Id₀ (set Efd = Efd₀ for consistent IC)
"""
@mtkmodel SMIBFluxDecayDAE begin
    @parameters begin
        H       = 5.0,   [description = "Inertia constant [s]"]
        D_damp  = 0.1,   [description = "Damping coefficient [pu/pu]"]
        Pm      = 0.8,   [description = "Mechanical power [pu]"]
        Xd      = 1.8,   [description = "d-axis synchronous reactance [pu]"]
        X_dp    = 0.25,  [description = "d-axis transient reactance [pu]"]
        Xq      = 1.7,   [description = "q-axis synchronous reactance [pu]"]
        X_e     = 0.1,   [description = "External reactance [pu]"]
        V_inf   = 1.0,   [description = "Infinite-bus voltage [pu]"]
        T_d0p   = 8.0,   [description = "d-axis open-circuit transient time constant [s]"]
        Efd     = 1.05,  [description = "Field voltage [pu] (set equal to E_q0 for IC)"]
        omega_0 = 314.159265358979, [description = "Synchronous speed [rad/s]"]
    end
    @variables begin
        omega(t) = 0.0,  [description = "Per-unit speed deviation [pu]"]
        delta(t) = 0.0,  [description = "Rotor angle [rad]"]
        E_qp(t)  = 1.05, [description = "d-axis transient EMF [pu]"]
        Id(t),            [description = "d-axis current [pu] — algebraic, no IC"]
        Pe(t),            [description = "Electrical power [pu] — algebraic, no IC"]
    end
    @equations begin
        # d-axis current from stator + network KVL
        Id ~ (E_qp - V_inf * cos(delta)) / (X_dp + X_e)
        # Electrical power (with salient-pole reluctance component)
        Pe ~ E_qp * V_inf * sin(delta) / (X_dp + X_e) +
             (X_dp - Xq) * V_inf^2 * sin(2 * delta) /
             (2 * (X_dp + X_e) * (Xq + X_e))
        # Flux decay ODE
        T_d0p * D(E_qp) ~ Efd - E_qp - (Xd - X_dp) * Id
        # Swing equation
        D(omega) ~ (Pm - Pe - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
    end
end
