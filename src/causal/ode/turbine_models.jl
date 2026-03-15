# ============================================================
# file: src/causal/ode/turbine_models.jl
# purpose: Causal ODE models for hydraulic and steam turbines.
#
# Physical context
# ----------------
# These are Path-A causal models: inputs are held as constant
# parameters (gate opening G, net head h, speed deviation omega).
# They complement the Path-B acausal HydroTurbine in
# src/acausal/components/turbine.jl by providing standalone
# ODE blocks suitable for block-diagram simulations.
#
# Implemented models
# ------------------
#   NonlinearHydroTurbine  — IEEE simplified nonlinear model
#                            (elastic water column, one state q)
#   LinearHydroTurbine     — Linearized Padé approximation
#                            G(s) = (1 - T_w·s/2)/(1 + T_w·s/2)
#   ReheatSteamTurbine     — IEEE two-stage reheat steam turbine
#                            (HP + reheater + crossover, 2 states)
#
# Reference:
#   IEEE Std 1207-2011 (hydro turbine governor models)
#   Kundur (1994) §11.1 (hydro), §11.2 (steam)
#   Anderson & Fouad (2003) §11.3
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  NonlinearHydroTurbine                                              #
# ------------------------------------------------------------------ #
"""
    NonlinearHydroTurbine

IEEE simplified nonlinear hydro turbine with elastic water column
(first-order penstock inertia).

**State equation** (normalized per-unit quantities)
```
T_w · dq/dt = G · √h − q       [penstock water column inertia]
Pm           = At · q · h − D_turb · omega
```

The state `q` is the normalized volumetric flow through the runner.
At steady state `q_ss = G_ss · √h_ss` and `Pm_ss = At · G_ss · h_ss^(3/2)`.

**Parameters**
- `At`      : Turbine gain [pu power / pu flow / pu head]  (default 1.1)
- `D_turb`  : Self-damping coefficient [pu power / pu speed]  (default 0.5)
- `T_w`     : Water starting time [s]  (default 1.0)
              Physically T_w = L·Q₀/(g·A·H₀) where L is penstock length.
- `G`       : Gate opening [pu]  (constant parameter; default 1.0)
- `h`       : Normalized net head [pu]  (constant parameter; default 1.0)
- `omega`   : Per-unit speed deviation [pu]  (constant parameter; default 0.0)

**States**
- `q(t)` : Normalized flow rate [pu]

**Observed / output**
- `Pm(t)` : Mechanical power output [pu]

**Initialization**
At steady state: `q_ss = G · √h`, so set IC `q => G * sqrt(h)`.
At nominal (G=1, h=1): `q_ss = 1.0`, `Pm_ss = At − D_turb·omega`.

**Limitation** `sqrt(h)` is undefined for h < 0. The head parameter must
remain positive throughout the simulation (standard for normal operation).
"""
@mtkmodel NonlinearHydroTurbine begin
    @parameters begin
        At     = 1.1,  [description = "Turbine gain [pu power / pu flow / pu head]"]
        D_turb = 0.5,  [description = "Self-damping coefficient [pu]"]
        T_w    = 1.0,  [description = "Water starting time [s]"]
        G      = 1.0,  [description = "Gate opening [pu] — constant input parameter"]
        h      = 1.0,  [description = "Normalized net head [pu] — constant input parameter"]
        omega  = 0.0,  [description = "Per-unit speed deviation [pu] — constant input parameter"]
    end
    @variables begin
        q(t)  = 1.0, [description = "Normalized flow rate [pu]"]
        Pm(t),        [description = "Mechanical power output [pu] — algebraic, no IC"]
    end
    @equations begin
        # Penstock water column inertia: demand flow G·√h drives actual flow q
        T_w * D(q) ~ G * sqrt(h) - q
        # Mechanical power with self-damping (turbine slows when overspeeding)
        Pm         ~ At * q * h - D_turb * omega
    end
end


# ------------------------------------------------------------------ #
#  LinearHydroTurbine                                                 #
# ------------------------------------------------------------------ #
"""
    LinearHydroTurbine

Linearized hydro turbine model (Padé approximation of penstock inertia).

Implements the ideal, lossless transfer function from gate deviation to
mechanical power deviation (Kundur 1994 §11.1.3):

```
ΔPm(s)     1 − (T_w/2)·s
——————— = ———————————————————
ΔG(s)      1 + (T_w/2)·s
```

This is a first-order all-pass filter whose step response dips negative
before recovering — characteristic of the hydro turbine "non-minimum
phase" behaviour.

**State-space realization** (let a = T_w/2)
```
a · ẋ  = −x + G           [internal filter state]
Pm     = 2·x − G − D_turb·omega
```

At DC (s=0): `Pm = G` ✓ (unity steady-state gain).  At t=0⁺ after a
step ΔG: `Pm` jumps to `−ΔG + Pm_0` (negative initial response) before
recovering to `G` — the hallmark of hydraulic turbine regulation.

**Parameters**
- `D_turb`  : Self-damping coefficient [pu]  (default 0.5)
- `T_w`     : Water starting time [s]  (default 1.0)
- `G`       : Gate opening [pu]  (constant input parameter; default 1.0)
- `omega`   : Per-unit speed deviation [pu]  (constant input; default 0.0)

**States**
- `x(t)` : Internal Padé filter state [pu]  (IC = G for zero initial output error)

**Observed / output**
- `Pm(t)` : Mechanical power output [pu]

**Initialization**
For equilibrium: `x_ss = G`, then `Pm_ss = 2·G − G = G`.
Set IC `x => G_value`.

**Limitation** Valid only for small deviations around the linearization
point.  For large-signal transients use `NonlinearHydroTurbine`.
"""
@mtkmodel LinearHydroTurbine begin
    @parameters begin
        D_turb = 0.5,  [description = "Self-damping coefficient [pu]"]
        T_w    = 1.0,  [description = "Water starting time [s]"]
        G      = 1.0,  [description = "Gate opening [pu] — constant input parameter"]
        omega  = 0.0,  [description = "Per-unit speed deviation [pu] — constant input parameter"]
    end
    @variables begin
        x(t)  = 1.0, [description = "Padé filter state [pu]  (IC = G for zero output error)"]
        Pm(t),        [description = "Mechanical power output [pu] — algebraic, no IC"]
    end
    @equations begin
        # Padé state: (T_w/2) · ẋ = -x + G
        (T_w / 2) * D(x) ~ -x + G
        # Output: Pm = 2x - G  (gives TF = (1 - T_w·s/2)/(1 + T_w·s/2))
        Pm ~ 2 * x - G - D_turb * omega
    end
end


# ------------------------------------------------------------------ #
#  ReheatSteamTurbine                                                 #
# ------------------------------------------------------------------ #
"""
    ReheatSteamTurbine

IEEE two-stage reheat steam turbine with high-pressure (HP),
reheater, and intermediate/low-pressure (IP/LP) stages.

**Model topology**
```
         F_HP                              +──→ P_HP  = F_HP · G
G ──────────────────────────────────────► ┤
         1                  F_IP           +──→ P_IP  = F_IP · x1
  ──────────────── x1 ──────────────────► ┤
       1 + T_RH·s                          +──→ P_LP  = F_LP · x2
                    1
              ──────────── x2 ───────────►
                 1 + T_CO·s
```

**State equations**
```
T_RH · ẋ₁ = G  − x₁         [reheater: steam from HP throttle valve]
T_CO · ẋ₂ = x₁ − x₂         [crossover: steam between IP and LP stages]
Pm = F_HP·G + F_IP·x₁ + (1 − F_HP − F_IP)·x₂ − D_turb·omega
```

At steady state (G const, omega=0): `x1_ss = G`, `x2_ss = G`,
`Pm_ss = (F_HP + F_IP + F_LP)·G = G` ✓

**Parameters**
- `F_HP`    : HP turbine power fraction [-]  (default 0.3; typical 0.25–0.35)
- `T_RH`    : Reheater time constant [s]  (default 7.0; typical 5–10 s)
- `F_IP`    : IP turbine power fraction [-]  (default 0.4; typical 0.30–0.45)
- `T_CO`    : Crossover piping time constant [s]  (default 0.5; typical 0.3–0.6 s)
              LP fraction is `F_LP = 1 − F_HP − F_IP` (computed, not a parameter)
- `D_turb`  : Self-damping coefficient [pu]  (default 0.5)
- `G`       : Gate (valve) opening [pu]  (constant input parameter; default 1.0)
- `omega`   : Per-unit speed deviation [pu]  (constant input; default 0.0)

**States**
- `x1(t)` : Reheater steam flow state [pu]  (IC = G for equilibrium)
- `x2(t)` : Crossover steam flow state [pu]  (IC = G for equilibrium)

**Observed / output**
- `Pm(t)` : Total mechanical power output [pu]

**Initialization**
For steady state: set IC `x1 => G_value, x2 => G_value`.
At nominal (G=1): `x1_ss = x2_ss = 1.0`, `Pm_ss = 1.0`.

**Limitation** Full IEEEG1 / IEEE Std 1207 steam model includes additional
governor valve and intercept valve limits — deferred to M7.
"""
@mtkmodel ReheatSteamTurbine begin
    @parameters begin
        F_HP   = 0.3,  [description = "HP turbine power fraction [-]"]
        T_RH   = 7.0,  [description = "Reheater time constant [s]"]
        F_IP   = 0.4,  [description = "IP turbine power fraction [-]"]
        T_CO   = 0.5,  [description = "Crossover time constant [s]"]
        D_turb = 0.5,  [description = "Self-damping coefficient [pu]"]
        G      = 1.0,  [description = "Valve (gate) opening [pu] — constant input parameter"]
        omega  = 0.0,  [description = "Per-unit speed deviation [pu] — constant input parameter"]
    end
    @variables begin
        x1(t) = 1.0, [description = "Reheater steam flow state [pu]"]
        x2(t) = 1.0, [description = "Crossover steam flow state [pu]"]
        Pm(t),        [description = "Total mechanical power output [pu] — algebraic, no IC"]
    end
    @equations begin
        # Reheater: integrates valve steam into reheated steam x1
        T_RH * D(x1) ~ G  - x1
        # Crossover: integrates reheated steam x1 into LP steam x2
        T_CO * D(x2) ~ x1 - x2
        # Total power: weighted sum of all three turbine stages
        Pm ~ F_HP * G + F_IP * x1 + (1 - F_HP - F_IP) * x2 - D_turb * omega
    end
end
