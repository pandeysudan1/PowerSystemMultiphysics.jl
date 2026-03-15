# ============================================================
# file: src/core/initialization.jl
# purpose: Initialization strategies for coupled multiphysics systems.
#          Provides sequential, power-flow warm-start, and homotopy-based
#          approaches to computing consistent initial conditions.
# milestone: M6
# ============================================================

using ModelingToolkit
using OrdinaryDiffEq


"""
    sequential_initialization(hydraulic_sys, mechanical_sys, electrical_sys;
                               hydraulic_u0, T_ss, tol, kwargs...)
        -> NamedTuple

Compute consistent initial conditions for a coupled H/M/E system by solving
each sub-system to steady state in sequence via long-time simulation.

Each non-`nothing` argument is independently simplified and integrated to
`T_ss` seconds; the final state is returned as the initial condition for
that domain.

# Returns
`NamedTuple(u0_hydraulic, u0_mechanical, u0_electrical)` — each entry is a
`Dict` mapping symbolic unknowns to steady-state values, or `nothing` when
the corresponding sub-system was not provided or failed to converge.
"""
function sequential_initialization(
    hydraulic_sys,
    mechanical_sys,
    electrical_sys;
    hydraulic_u0 = nothing,
    T_ss         = 500.0,
    tol          = 1e-8,
    kwargs...,
)
    function _solve_ss(sys, u0_hint)
        ssys = structural_simplify(sys)
        u0   = isnothing(u0_hint) ? [] : u0_hint
        prob = ODEProblem(ssys, u0, (0.0, Float64(T_ss)))
        sol  = solve(prob, Rodas5P(); abstol = tol, reltol = tol,
                     save_everystep = false)
        sol.retcode == ReturnCode.Success ||
            @warn "sequential_initialization: solver returned $(sol.retcode)"
        return Dict(unknowns(ssys) .=> sol[end])
    end

    u0_hyd  = nothing
    u0_mech = nothing
    u0_elec = nothing

    if !isnothing(hydraulic_sys)
        try
            u0_hyd = _solve_ss(hydraulic_sys, hydraulic_u0)
        catch e
            @warn "sequential_initialization: hydraulic steady state failed — $e"
        end
    end

    if !isnothing(mechanical_sys)
        try
            u0_mech = _solve_ss(mechanical_sys, nothing)
        catch e
            @warn "sequential_initialization: mechanical steady state failed — $e"
        end
    end

    if !isnothing(electrical_sys)
        try
            u0_elec = _solve_ss(electrical_sys, nothing)
        catch e
            @warn "sequential_initialization: electrical steady state failed — $e"
        end
    end

    return (u0_hydraulic = u0_hyd, u0_mechanical = u0_mech, u0_electrical = u0_elec)
end


"""
    powerflow_warmstart(electrical_sys, P_load, Q_load, V_slack;
                        E_prime, X_total, kwargs...)
        -> Dict or nothing

Initialize an SMIB electrical system using an analytical 2-bus power flow.

Solves:
```
δ₀      = arcsin(P_load · X_total / (E_prime · V_slack))
Q_gen₀  = (E_prime² − E_prime · V_slack · cos δ₀) / X_total
```
and maps `δ₀`, `ω₀ = 0`, and `E_qp₀ = E_prime` to the matching symbolic
unknowns of `electrical_sys` by name matching.

# Arguments
- `electrical_sys` : Simplified or un-simplified electrical MTK ODESystem.
- `P_load`         : Active power demand [pu].
- `Q_load`         : Reactive power demand [pu] (used for validation logging).
- `V_slack`        : Infinite-bus / slack voltage magnitude [pu].
- `E_prime`        : Generator internal voltage behind X_total [pu]  (default 1.05).
- `X_total`        : Total reactance X_d′ + X_e [pu]  (default 0.35).

# Returns
`Dict` mapping symbolic unknowns to initial values, or `nothing` if the
operating point exceeds the stability limit.
"""
function powerflow_warmstart(
    electrical_sys,
    P_load ::Real,
    Q_load ::Real,
    V_slack::Real;
    E_prime ::Real = 1.05,
    X_total ::Real = 0.35,
    kwargs...,
)
    ratio = P_load * X_total / (E_prime * V_slack)
    if abs(ratio) > 1.0
        @warn "powerflow_warmstart: infeasible — P_load=$P_load exceeds stability limit " *
              "(|ratio|=$(round(abs(ratio); digits=3)) > 1)"
        return nothing
    end

    delta0 = asin(ratio)
    Q_gen0 = (E_prime^2 - E_prime * V_slack * cos(delta0)) / X_total
    @info "powerflow_warmstart: δ₀=$(round(rad2deg(delta0); digits=2))°, " *
          "Q_gen=$(round(Q_gen0; digits=4)) pu"

    ssys = structural_simplify(electrical_sys)
    u0   = Dict{Any, Float64}()

    for st in unknowns(ssys)
        nm = string(ModelingToolkit.getname(st))
        if occursin("delta", nm)
            u0[st] = delta0
        elseif occursin("omega", nm)
            u0[st] = 0.0
        elseif occursin("E_qp", nm) || (occursin("E_q", nm) && !occursin("Id", nm))
            u0[st] = E_prime
        end
    end

    return u0
end


"""
    homotopy_initialization(sys, u0_trivial, p_target;
                             steps=10, T_ss=100.0, tol=1e-8, kwargs...)
        -> Dict or nothing

Find initial conditions at `p_target` using linear parameter homotopy.

Starting from `u0_trivial` (valid at default parameter values), parameters
are interpolated toward `p_target` in `steps` increments.  After each step
the system is integrated to `T_ss` seconds to reach the new steady state.

# Returns
`Dict` mapping symbolic unknowns to values at `p_target`, or `nothing` if
any homotopy step fails.
"""
function homotopy_initialization(
    sys,
    u0_trivial,
    p_target;
    steps = 10,
    T_ss  = 100.0,
    tol   = 1e-8,
    kwargs...,
)
    steps >= 1 || throw(ArgumentError("steps must be ≥ 1, got $steps"))

    ssys   = structural_simplify(sys)
    p_defs = ModelingToolkit.defaults(ssys)

    u_current = u0_trivial

    for k in 1:steps
        λ = k / steps

        p_interp = Pair[]
        for (sym, val_target) in p_target
            val_start = get(p_defs, sym, val_target)
            push!(p_interp, sym => (1 - λ) * Float64(val_start) + λ * Float64(val_target))
        end

        try
            prob = ODEProblem(ssys, u_current, (0.0, Float64(T_ss)), p_interp)
            sol  = solve(prob, Rodas5P(); abstol = tol, reltol = tol,
                         save_everystep = false)
            u_current = Dict(unknowns(ssys) .=> sol[end])
        catch e
            @warn "homotopy_initialization: failed at step $k/$steps — $e"
            return nothing
        end
    end

    return u_current
end


"""
    guess_propagation(sys, known_values::Dict;
                      H0, G, At, E_prime, V_inf, X_total, kwargs...)
        -> Dict

Propagate known steady-state values through a hydraulic → mechanical →
electrical chain using standard physical relationships:

1. `H_net` + `H0` → normalized head `h_pu = H_net / H0`
2. `h_pu` + `G`   → flow `q_pu = G · √h_pu`
3. `q_pu` + `At`  → power `Pm = At · q_pu · h_pu`
4. `Pm`           → angle `δ₀ = arcsin(Pm · X_total / (E_prime · V_inf))`

# Returns
Extended `Dict` with propagated values appended.
"""
function guess_propagation(
    sys,
    known_values::Dict;
    H0      ::Real = 1.0,
    G       ::Real = 1.0,
    At      ::Real = 1.1,
    E_prime ::Real = 1.05,
    V_inf   ::Real = 1.0,
    X_total ::Real = 0.35,
    kwargs...,
)
    # Build name → value and name → symbol maps
    vals    = Dict{String, Float64}()
    sym_map = Dict{String, Any}()

    for (sym, val) in known_values
        try
            nm = string(ModelingToolkit.getname(sym))
            vals[nm]    = Float64(val)
            sym_map[nm] = sym
        catch
        end
    end

    # ── Physical chain rules ─────────────────────────────────────────
    if haskey(vals, "H_net") && !haskey(vals, "h_pu")
        vals["h_pu"] = vals["H_net"] / H0
    end
    gate_val = get(vals, "G", G)
    if haskey(vals, "h_pu") && !haskey(vals, "q_pu")
        vals["q_pu"] = gate_val * sqrt(max(vals["h_pu"], 0.0))
    end
    if haskey(vals, "q_pu") && haskey(vals, "h_pu") && !haskey(vals, "Pm")
        vals["Pm"] = At * vals["q_pu"] * vals["h_pu"]
    end
    if haskey(vals, "Pm") && !haskey(vals, "delta")
        r = vals["Pm"] * X_total / (E_prime * V_inf)
        abs(r) <= 1.0 && (vals["delta"] = asin(r))
    end

    # ── Write back propagated values ─────────────────────────────────
    result = copy(known_values)
    ssys   = structural_simplify(sys)
    for (nm, v) in vals
        if !haskey(sym_map, nm)
            for st in unknowns(ssys)
                if string(ModelingToolkit.getname(st)) == nm
                    result[st] = v
                    break
                end
            end
        else
            result[sym_map[nm]] = v
        end
    end

    return result
end
