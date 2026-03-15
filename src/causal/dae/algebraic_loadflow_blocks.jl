# ============================================================
# file: src/causal/dae/algebraic_loadflow_blocks.jl
# purpose: Algebraic power balance (load flow) equations suitable
#          for embedding in MTK DAE systems.
# milestone: M4
#
# Implemented models
# ------------------
#   TwoBusLoadFlow     — static 2-bus power flow (algebraic, no states)
#   SMIBPowerBalance   — SMIB algebraic power from δ and E′
#
# Reference:
#   Kundur (1994) §6; Glover, Sarma & Overbye (2012) §5
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  TwoBusLoadFlow  — static two-bus network                          #
# ------------------------------------------------------------------ #
"""
    TwoBusLoadFlow

Static two-bus power flow equations (purely algebraic).

Models the active and reactive power flowing FROM bus 1 TO bus 2 through
a series R+jX branch, with shunt capacitance B/2 at each end (pi-model).

**Equations** (Vf = V1, Vt = V2, θ = θ1 − θ2, Gs = R/(R²+X²), Bs = -X/(R²+X²)):
```
P_from = Vf²·Gs − Vf·Vt·(Gs·cos θ + Bs·sin θ)   [from-bus injection to branch]
Q_from = −Vf²·(Bs+B/2) + Vf·Vt·(Bs·cos θ−Gs·sin θ)
P_to   = Vt²·Gs − Vt·Vf·(Gs·cos θ−Bs·sin θ)     [to-bus injection from branch]
Q_to   = −Vt²·(Bs+B/2) + Vt·Vf·(Bs·cos θ+Gs·sin θ)
P_loss = P_from + P_to                             [ohmic losses ≥ 0]
```

**Parameters**
- `R`     : Series resistance [pu]  (default 0.01)
- `X`     : Series reactance [pu]  (default 0.1)
- `B`     : Total shunt susceptance [pu]  (default 0.02)
- `V1`    : From-bus voltage magnitude [pu]  (default 1.0)
- `V2`    : To-bus voltage magnitude [pu]  (default 1.0)
- `theta1`: From-bus voltage angle [rad]  (default 0.1)
- `theta2`: To-bus voltage angle [rad]  (default 0.0)

**Algebraic outputs**
- `P_from(t)`, `Q_from(t)` : Power entering branch at from-bus [pu]
- `P_to(t)`,   `Q_to(t)`   : Power entering bus from branch at to-bus [pu]
- `P_loss(t)`              : Active power loss [pu]

**Initialization** Purely algebraic (no states).
"""
@mtkmodel TwoBusLoadFlow begin
    @parameters begin
        R      = 0.01,  [description = "Series resistance [pu]"]
        X      = 0.1,   [description = "Series reactance [pu]"]
        B      = 0.02,  [description = "Shunt susceptance [pu]"]
        V1     = 1.0,   [description = "From-bus voltage magnitude [pu]"]
        V2     = 1.0,   [description = "To-bus voltage magnitude [pu]"]
        theta1 = 0.1,   [description = "From-bus voltage angle [rad]"]
        theta2 = 0.0,   [description = "To-bus voltage angle [rad]"]
    end
    @variables begin
        P_from(t),  [description = "Active power entering branch at from-bus [pu]"]
        Q_from(t),  [description = "Reactive power entering branch at from-bus [pu]"]
        P_to(t),    [description = "Active power entering to-bus from branch [pu]"]
        Q_to(t),    [description = "Reactive power entering to-bus from branch [pu]"]
        P_loss(t),  [description = "Active power loss [pu]"]
    end
    @equations begin
        # From-bus power into branch (positive = power leaves from-bus)
        P_from  ~ V1^2 * R / (R^2 + X^2) -
                  V1 * V2 * (R / (R^2 + X^2) * cos(theta1 - theta2) +
                              (-X / (R^2 + X^2)) * sin(theta1 - theta2))
        Q_from  ~ -V1^2 * (-X / (R^2 + X^2) + B / 2) +
                   V1 * V2 * ((-X / (R^2 + X^2)) * cos(theta1 - theta2) -
                               R / (R^2 + X^2) * sin(theta1 - theta2))
        # To-bus power from branch (positive = power enters to-bus)
        P_to    ~ V2^2 * R / (R^2 + X^2) -
                  V2 * V1 * (R / (R^2 + X^2) * cos(theta1 - theta2) -
                              (-X / (R^2 + X^2)) * sin(theta1 - theta2))
        Q_to    ~ -V2^2 * (-X / (R^2 + X^2) + B / 2) +
                   V2 * V1 * ((-X / (R^2 + X^2)) * cos(theta1 - theta2) +
                               R / (R^2 + X^2) * sin(theta1 - theta2))
        # Power loss = power in minus power out
        P_loss  ~ P_from + P_to
    end
end


# ------------------------------------------------------------------ #
#  SMIBPowerBalance  — algebraic Pe for SMIB                         #
# ------------------------------------------------------------------ #
"""
    SMIBPowerBalance

Algebraic power balance block for a SMIB network.

Computes the generator electrical power Pe from the generator internal
voltage E′, rotor angle δ, and the combined generator + network reactance.
Useful as a stand-alone algebraic block to embed in a larger DAE system.

**Equations**
```
Pe = (E_prime · V_inf / X_total) · sin(delta)   [classical SMIB formula]
Q_gen = (E_prime² / X_total) − (E_prime · V_inf / X_total) · cos(delta)
V_term = √(E_prime² + (X_total · I_a)² − 2·E_prime·V_inf·cos(delta))  [approx]
```
where X_total = X_d′ + X_e.

**Parameters**
- `E_prime` : Internal voltage [pu]  (default 1.05)
- `V_inf`   : Infinite-bus voltage [pu]  (default 1.0)
- `X_dp`    : d-axis transient reactance [pu]  (default 0.25)
- `X_e`     : External reactance [pu]  (default 0.1)
- `delta`   : Rotor angle [rad]  (constant parameter; default 0.3)

**Algebraic outputs**
- `Pe(t)`    : Generator active power output [pu]
- `Q_gen(t)` : Generator reactive power output [pu]

**Initialization** Purely algebraic.
"""
@mtkmodel SMIBPowerBalance begin
    @parameters begin
        E_prime = 1.05, [description = "Generator internal voltage [pu]"]
        V_inf   = 1.0,  [description = "Infinite-bus voltage [pu]"]
        X_dp    = 0.25, [description = "d-axis transient reactance [pu]"]
        X_e     = 0.1,  [description = "External reactance [pu]"]
        delta   = 0.3,  [description = "Rotor angle [rad] — constant parameter"]
    end
    @variables begin
        Pe(t),    [description = "Active power output [pu] — algebraic"]
        Q_gen(t), [description = "Reactive power output [pu] — algebraic"]
    end
    @equations begin
        Pe    ~ (E_prime * V_inf / (X_dp + X_e)) * sin(delta)
        Q_gen ~ (E_prime^2 / (X_dp + X_e)) -
                 (E_prime * V_inf / (X_dp + X_e)) * cos(delta)
    end
end
