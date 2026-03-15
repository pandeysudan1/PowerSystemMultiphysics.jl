# ============================================================
# file: src/causal/hybrid/switched_models.jl
# purpose: Hybrid (continuous + discrete) component models with
#          mode switching. Includes fault-on/fault-off network,
#          protection relay model stub, and mode-switched load.
# milestone: M4
# ============================================================

using ModelingToolkit


"""
    fault_on_off_smib(; t_fault, t_clear, ...) -> ODESystem

SMIB swing equation with a three-phase fault event modelled via MTK timed
discrete events.

At `t = t_fault` the external reactance `Xe_p` is dropped to `X_fault`
(near-zero, simulating a bolted three-phase fault). At `t = t_clear` it is
restored to `X_e` (fault cleared).

**States**: `omega(t)`, `delta(t)`
**Algebraic**: `Pe(t)`

# Parameters
- `H`       : Inertia constant [s]  (default 5.0)
- `D_damp`  : Damping coefficient [pu]  (default 0.1)
- `Pm`      : Mechanical power [pu]  (default 0.8)
- `E_prime` : Internal voltage [pu]  (default 1.05)
- `X_dp`    : d-axis transient reactance [pu]  (default 0.25)
- `X_e`     : Normal external reactance [pu]  (default 0.1)
- `X_fault` : Fault impedance [pu]  (default 1e-3)
- `V_inf`   : Infinite-bus voltage [pu]  (default 1.0)
- `omega_0` : Synchronous speed [rad/s]  (default 2π×50)
- `t_fault` : Fault application time [s]  (default 0.1)
- `t_clear` : Fault clearing time [s]  (default 0.2)

# Example
```julia
sys  = fault_on_off_smib(t_fault = 0.1, t_clear = 0.25)
ssys = structural_simplify(sys)
delta0 = smib_dae_equilibrium_angle(0.8, 1.05, 1.0, 0.25, 0.1)
u0   = [ssys.omega => 0.0, ssys.delta => delta0]
prob = ODEProblem(ssys, u0, (0.0, 5.0))
sol  = solve(prob, Rodas5P())
```
"""
function fault_on_off_smib(;
    H      ::Real = 5.0,
    D_damp ::Real = 0.1,
    Pm     ::Real = 0.8,
    E_prime::Real = 1.05,
    X_dp   ::Real = 0.25,
    X_e    ::Real = 0.1,
    X_fault::Real = 1e-3,
    V_inf  ::Real = 1.0,
    omega_0::Real = 314.159265358979,
    t_fault::Real = 0.1,
    t_clear::Real = 0.2,
    name   ::Symbol = :fault_smib,
)::ODESystem
    t_fault < t_clear || throw(ArgumentError("t_clear must be strictly greater than t_fault"))

    @parameters (
        H_p      = H,
        D_p      = D_damp,
        Pm_p     = Pm,
        Ep_p     = E_prime,
        Xdp_p    = X_dp,
        Xe_p     = X_e,
        Vinf_p   = V_inf,
        omega0_p = omega_0,
    )
    @variables (
        omega(t) = 0.0,
        delta(t) = 0.0,
        Pe(t),
    )

    eqs = [
        Pe       ~ (Ep_p * Vinf_p / (Xdp_p + Xe_p)) * sin(delta),
        D(omega) ~ (Pm_p - Pe - D_p * omega) / (2 * H_p),
        D(delta) ~ omega0_p * omega,
    ]

    # Timed discrete events: fault-on at t_fault, fault-clear at t_clear
    discrete_events = [
        Float64(t_fault) => [Xe_p ~ Float64(X_fault)],
        Float64(t_clear) => [Xe_p ~ Float64(X_e)],
    ]

    return ODESystem(
        eqs, t, [omega, delta, Pe],
        [H_p, D_p, Pm_p, Ep_p, Xdp_p, Xe_p, Vinf_p, omega0_p];
        name            = name,
        discrete_events = discrete_events,
    )
end


"""
    mode_switched_load(; P_normal, Q_normal, P_shed, Q_shed, t_shed, name)
        -> ODESystem

Purely algebraic load model that sheds power at time `t_shed`.

Active power `P_load` and reactive power `Q_load` are mutable parameters that
start at their normal values and are set to the shed values by a timed discrete
event at `t = t_shed`.

**Algebraic outputs**: `P(t)`, `Q(t)`

# Parameters
- `P_normal`: Pre-shed active power [pu]  (default 1.0)
- `Q_normal`: Pre-shed reactive power [pu]  (default 0.4)
- `P_shed`  : Post-shed active power [pu]  (default 0.0)
- `Q_shed`  : Post-shed reactive power [pu]  (default 0.0)
- `t_shed`  : Load shedding time [s]  (default 1.0)
"""
function mode_switched_load(;
    P_normal::Real   = 1.0,
    Q_normal::Real   = 0.4,
    P_shed  ::Real   = 0.0,
    Q_shed  ::Real   = 0.0,
    t_shed  ::Real   = 1.0,
    name    ::Symbol = :switched_load,
)::ODESystem
    t_shed >= 0 || throw(ArgumentError("t_shed must be non-negative, got $t_shed"))

    @parameters (
        P_load = P_normal,
        Q_load = Q_normal,
    )
    @variables (
        P(t),
        Q(t),
    )

    eqs = [
        P ~ P_load,
        Q ~ Q_load,
    ]

    discrete_events = [
        Float64(t_shed) => [P_load ~ Float64(P_shed), Q_load ~ Float64(Q_shed)],
    ]

    return ODESystem(
        eqs, t, [P, Q], [P_load, Q_load];
        name            = name,
        discrete_events = discrete_events,
        defaults        = Dict(P_load => Float64(P_normal), Q_load => Float64(Q_normal)),
    )
end
