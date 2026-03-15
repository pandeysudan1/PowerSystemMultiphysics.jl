# ============================================================
# file: src/acausal/assemblies/ibg_test_system.jl
# purpose: Inverter-based generation (IBG) test system assembly.
#          Implements two causal @mtkmodel IBG representations plus a
#          factory function that selects the requested mode.
#          Tests Benchmark B8.
# milestone: M5
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  GridFormingIBG  — virtual synchronous machine (VSM) model         #
# ------------------------------------------------------------------ #
"""
    GridFormingIBG

Grid-forming inverter-based generator modelled as a virtual synchronous
machine (VSM).

The inverter emulates synchronous-generator swing dynamics via a virtual
inertia `J_vir` and droop coefficient `D_f`, and controls its terminal
voltage magnitude through a first-order excitation loop.

**State equations**
```
J_vir · dΔω/dt = P_ref − Pe − D_f · Δω        [virtual swing equation]
dδ/dt          = Δω                              [angle dynamics]
T_v · dV_t/dt  = V_ref − V_t                    [voltage control]
Pe             = (V_t · V_inf / X_vir) · sin(δ) [SMIB power flow, algebraic]
```

**Parameters**
- `J_vir`  : Virtual inertia [pu·s²]  (default 0.1)
- `D_f`    : Virtual damping [pu]  (default 20.0)
- `P_ref`  : Active power reference [pu]  (default 0.5)
- `V_ref`  : Terminal voltage reference [pu]  (default 1.0)
- `X_vir`  : Virtual coupling reactance [pu]  (default 0.15)
- `V_inf`  : Grid voltage [pu]  (default 1.0)
- `T_v`    : Voltage control time constant [s]  (default 0.02)

**States**: `omega(t)`, `delta(t)`, `V_t(t)`
**Algebraic**: `Pe(t)`
"""
@mtkmodel GridFormingIBG begin
    @parameters begin
        J_vir = 0.1,   [description = "Virtual inertia [pu·s²]"]
        D_f   = 20.0,  [description = "Virtual damping [pu]"]
        P_ref = 0.5,   [description = "Active power reference [pu]"]
        V_ref = 1.0,   [description = "Voltage reference [pu]"]
        X_vir = 0.15,  [description = "Virtual coupling reactance [pu]"]
        V_inf = 1.0,   [description = "Grid voltage magnitude [pu]"]
        T_v   = 0.02,  [description = "Voltage control time constant [s]"]
    end
    @variables begin
        omega(t) = 0.0,  [description = "Per-unit speed deviation [pu]"]
        delta(t) = 0.0,  [description = "Virtual rotor angle [rad]"]
        V_t(t)   = 1.0,  [description = "Terminal voltage magnitude [pu]"]
        Pe(t),            [description = "Active power output [pu] — algebraic"]
    end
    @equations begin
        Pe       ~ (V_t * V_inf / X_vir) * sin(delta)
        D(omega) ~ (P_ref - Pe - D_f * omega) / J_vir
        D(delta) ~ omega
        T_v * D(V_t) ~ V_ref - V_t
    end
end


# ------------------------------------------------------------------ #
#  GridFollowingIBG  — PLL + current-controlled inverter             #
# ------------------------------------------------------------------ #
"""
    GridFollowingIBG

Grid-following inverter-based generator with a phase-locked loop (PLL)
and first-order active/reactive power control dynamics.

**State equations**
```
T_pll · dθ_pll/dt = delta_grid − θ_pll     [PLL tracks grid angle]
T_p   · dPe/dt    = P_ref − Pe              [active power ramp]
T_q   · dQe/dt    = Q_ref − Qe             [reactive power ramp]
```

**Parameters**
- `T_pll`     : PLL time constant [s]  (default 0.02)
- `T_p`       : Active power control time constant [s]  (default 0.05)
- `T_q`       : Reactive power control time constant [s]  (default 0.05)
- `P_ref`     : Active power reference [pu]  (default 0.5)
- `Q_ref`     : Reactive power reference [pu]  (default 0.0)
- `delta_grid`: Steady-state grid angle [rad]  (default 0.0)

**States**: `theta_pll(t)`, `Pe(t)`, `Qe(t)`
"""
@mtkmodel GridFollowingIBG begin
    @parameters begin
        T_pll      = 0.02, [description = "PLL time constant [s]"]
        T_p        = 0.05, [description = "Active power control time constant [s]"]
        T_q        = 0.05, [description = "Reactive power control time constant [s]"]
        P_ref      = 0.5,  [description = "Active power reference [pu]"]
        Q_ref      = 0.0,  [description = "Reactive power reference [pu]"]
        delta_grid = 0.0,  [description = "Steady-state grid angle [rad]"]
    end
    @variables begin
        theta_pll(t) = 0.0,  [description = "PLL angle estimate [rad]"]
        Pe(t)        = 0.5,  [description = "Active power output [pu]"]
        Qe(t)        = 0.0,  [description = "Reactive power output [pu]"]
    end
    @equations begin
        T_pll * D(theta_pll) ~ delta_grid - theta_pll
        T_p   * D(Pe)        ~ P_ref - Pe
        T_q   * D(Qe)        ~ Q_ref - Qe
    end
end


# ------------------------------------------------------------------ #
#  ibg_test_system  — factory function                               #
# ------------------------------------------------------------------ #
"""
    ibg_test_system(; Pref, Qref, Vdc, mode, name) -> ODESystem

Build and return an IBG test system in one of two modes.

| `mode`            | Model            | States             |
|-------------------|------------------|--------------------|
| `:grid_forming`   | `GridFormingIBG` | ω, δ, V_t (3)      |
| `:grid_following` | `GridFollowingIBG`| θ_pll, Pe, Qe (3) |

**Keyword arguments**
- `Pref`  : Active power reference [pu]  (default 0.5)
- `Qref`  : Reactive power reference [pu]  (default 0.0)
- `Vdc`   : DC-link voltage [pu] (informational, default 1.1)
- `mode`  : `:grid_forming` or `:grid_following`  (default `:grid_forming`)
- `name`  : ODESystem name  (default `:ibg_test`)

# Example
```julia
sys  = ibg_test_system(Pref = 0.5, mode = :grid_forming)
ssys = structural_simplify(sys)
u0   = [ssys.ibg.omega => 0.0, ssys.ibg.delta => 0.0, ssys.ibg.V_t => 1.0]
prob = ODEProblem(ssys, u0, (0.0, 2.0))
sol  = solve(prob, Rodas5P())
```
"""
function ibg_test_system(;
    Pref::Real   = 0.5,
    Qref::Real   = 0.0,
    Vdc ::Real   = 1.1,
    mode::Symbol = :grid_forming,
    name::Symbol = :ibg_test,
)::ODESystem
    if mode == :grid_forming
        @named ibg = GridFormingIBG(P_ref = Pref)
        return ODESystem(Equation[], t; name = name, systems = [ibg])

    elseif mode == :grid_following
        @named ibg = GridFollowingIBG(P_ref = Pref, Q_ref = Qref)
        return ODESystem(Equation[], t; name = name, systems = [ibg])

    else
        throw(ArgumentError(
            "mode must be :grid_forming or :grid_following, got :$mode"
        ))
    end
end
