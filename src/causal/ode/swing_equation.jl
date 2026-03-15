# ============================================================
# file: src/causal/ode/swing_equation.jl
# purpose: Classical and extended swing equation models for
#          synchronous generators (Path A — causal ODE).
#
# Physical background
# -------------------
# The swing equation is the fundamental equation of motion for a
# synchronous generator rotor.  It is Newton's second law applied to
# the rotating mass:
#
#   J·(dω/dt) = T_m − T_e − D_damp·ω
#
# Expressed in per-unit with inertia constant H [s] and referencing to
# rated angular velocity ω₀ [rad/s]:
#
#   (2H/ω₀)·(dω/dt) = P_m − P_e − D_damp·ω      ... (1)
#   dδ/dt           = ω                            ... (2)
#
# where ω ≡ Δω = (ω_rotor − ω₀)/ω₀  is the per-unit speed deviation.
# δ [rad] is the rotor angle (electrical).
#
# This is a 2-state ODE system.  For DAE coupling to a network (P_e as
# an algebraic function of δ and bus voltages) see src/causal/dae/.
#
# Model variants implemented here
# --------------------------------
#   SwingEquation        — classical 2-state swing equation (P_e as parameter)
#   SwingEquationSMIB    — same, with Pe computed from SMIB algebraic formula
#                          Pe = (E'·V / X_d')·sin(δ)   [not yet implemented, M4 TODO]
#
# Reference:
#   Kundur (1994) §2.4
#   Anderson & Fouad (2003) §2.2
#   IEEE Std 1110-2002
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  SwingEquation  — classical 2-state model                           #
# ------------------------------------------------------------------ #
"""
    SwingEquation

Classical swing equation for a synchronous generator rotor.

**Equations** (per-unit, ω = per-unit speed deviation)
```
(2H)·dω/dt = P_m − P_e − D_damp·ω          (1)
dδ/dt       = ω₀·ω                          (2)
```

**Parameters**
- `H`       : Inertia constant [s]  (default 5.0; typical range 2–10 s)
- `D_damp`  : Per-unit damping coefficient [pu/pu]  (default 0.1)
- `P_m`     : Mechanical power input [pu]  (default 1.0)
- `P_e`     : Electrical power output [pu, constant parameter]  (default 0.0)
               Set P_e = P_m at initial steady state for ω₀ = 0 equilibrium.
- `omega_0` : Synchronous angular velocity [rad/s]  (default 2π×50 ≈ 314.16)

**States**
- `omega(t)` : Per-unit speed deviation Δω [pu].  At steady state ω=0.
- `delta(t)` : Rotor angle [rad].  Changes at rate ω₀·ω.

**Initialization**
For steady state: ω = 0 and P_m = P_e + D_damp·ω = P_e.
IC: `omega => 0.0`, `delta => δ₀` (operating angle, often 0.0 for reference).

**Simulation guide**
1. Steady state:  set P_e = P_m, IC (ω=0, δ=0) → zero trajectory.
2. Load rejection: set P_e = 0 suddenly (or via callback), observe ω rise.
3. Fault:         step P_e = 0 for t ∈ [t_fault, t_clear], then restore.

**Research gap** G3: Initializing δ₀ for a multi-machine network requires a
power-flow solution.  This standalone model uses δ₀ = 0 as a simplification.

**Limitations**
- P_e is a constant parameter here (open-loop).
- No automatic voltage regulator (AVR) or governor feedback.
- Network coupling requires DAE formulation → see `causal/dae/`.
"""
@mtkmodel SwingEquation begin
    @parameters begin
        H       = 5.0,   [description = "Inertia constant [s]"]
        D_damp  = 0.1,   [description = "Damping coefficient [pu/pu]"]
        P_m     = 1.0,   [description = "Mechanical power [pu]"]
        P_e     = 0.0,   [description = "Electrical power [pu] — set equal to P_m for steady state IC"]
        omega_0 = 314.159265358979, [description = "Synchronous speed [rad/s] = 2π×50"]
    end
    @variables begin
        omega(t) = 0.0, [description = "Per-unit speed deviation Δω [pu]"]
        delta(t) = 0.0, [description = "Rotor angle [rad]"]
    end
    @equations begin
        D(omega) ~ (P_m - P_e - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
    end
end


# ------------------------------------------------------------------ #
#  SwingEquationSMIB  — single-machine infinite-bus (SMIB)            #
# ------------------------------------------------------------------ #
"""
    SwingEquationSMIB

Classical swing equation with the electrical power P_e computed from the
SMIB steady-state formula rather than held as an external parameter.

**Additional algebraic equation**
```
P_e = (E_prime · V_inf / X_d_prime) · sin(δ)
```

**Combined system** (2 states, 1 observed P_e):
```
(2H)·dω/dt = P_m − E'·V/X'·sin(δ) − D·ω
dδ/dt       = ω₀·ω
P_e         = E'·V/X'·sin(δ)            [algebraic, observed]
```

**Parameters** (in addition to SwingEquation parameters)
- `E_prime`   : Generator internal voltage behind X_d' [pu]  (default 1.05)
- `V_inf`     : Infinite-bus voltage [pu]  (default 1.0)
- `X_d_prime` : Transient reactance [pu]  (default 0.3)

**Initialization** At equilibrium P_m = E'·V/X'·sin(δ₀), so the initial
rotor angle is δ₀ = arcsin(P_m·X'/(E'·V)).

**Limitation** This is the classical (constant-flux) model.
Flux dynamics and AVR are absent → suitable for first-swing studies only.
"""
@mtkmodel SwingEquationSMIB begin
    @parameters begin
        H           = 5.0,   [description = "Inertia constant [s]"]
        D_damp      = 0.1,   [description = "Damping coefficient [pu/pu]"]
        P_m         = 0.8,   [description = "Mechanical power [pu]"]
        omega_0     = 314.159265358979, [description = "Synchronous speed [rad/s]"]
        E_prime     = 1.05,  [description = "Generator internal voltage [pu]"]
        V_inf       = 1.0,   [description = "Infinite-bus voltage [pu]"]
        X_d_prime   = 0.3,   [description = "d-axis transient reactance [pu]"]
    end
    @variables begin
        omega(t) = 0.0, [description = "Per-unit speed deviation [pu]"]
        delta(t) = 0.0, [description = "Rotor angle [rad]"]
        P_e(t),          [description = "Electrical power [pu] — algebraic observed, no IC"]
    end
    @equations begin
        P_e      ~ (E_prime * V_inf / X_d_prime) * sin(delta)
        D(omega) ~ (P_m - P_e - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
    end
end


# ------------------------------------------------------------------ #
#  Helper: compute consistent SMIB initial rotor angle                #
# ------------------------------------------------------------------ #
"""
    smib_equilibrium_angle(P_m, E_prime, V_inf, X_d_prime) -> Float64

Compute the equilibrium rotor angle δ₀ [rad] for the SMIB model.

```
δ₀ = arcsin(P_m · X_d' / (E' · V_inf))
```

Returns `NaN` if |P_m · X_d' / (E' · V_inf)| > 1 (machine exceeds steady-state
stability limit).

# Example
```julia
delta0 = smib_equilibrium_angle(0.8, 1.05, 1.0, 0.3)  # ≈ 0.236 rad ≈ 13.5°
```
"""
function smib_equilibrium_angle(P_m::Real, E_prime::Real, V_inf::Real, X_d_prime::Real)::Float64
    ratio = P_m * X_d_prime / (E_prime * V_inf)
    if abs(ratio) > 1.0
        @warn "SMIB operating point exceeds stability limit (|ratio|=$(abs(ratio)) > 1). " *
              "P_m=$P_m, E'=$E_prime, V_inf=$V_inf, X_d'=$X_d_prime"
        return NaN
    end
    return asin(ratio)
end
