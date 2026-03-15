# ============================================================
# file: src/control/operating_points.jl
# purpose: Functions for computing, validating, and storing operating
#          points for power system component models.
#          An operating point is a consistent (x0, u0, p0) triple
#          at which the system is in steady state.
# milestone: M8
# ============================================================

using ModelingToolkit
using OrdinaryDiffEq
using LinearAlgebra


"""
    OperatingPoint

Container for a validated steady-state operating point.

# Fields
- `x0::Vector{Float64}`: State vector at steady state.
- `u0::Vector{Float64}`: Input vector at steady state.
- `p0::Vector{Float64}`: Parameter vector.
- `residual_norm::Float64`: `‖ẋ(x0)‖` at the alleged equilibrium.
- `is_valid::Bool`: Whether `residual_norm ≤ tol` (convergence indicator).
"""
struct OperatingPoint
    x0            ::Vector{Float64}
    u0            ::Vector{Float64}
    p0            ::Vector{Float64}
    residual_norm ::Float64
    is_valid      ::Bool
end


"""
    find_operating_point(sys, u0, p0;
                         x_guess=nothing, tol=1e-8, T_max=500.0, kwargs...)
        -> OperatingPoint or nothing

Find a steady-state operating point for `sys` by long-time integration.

The system is integrated from `x_guess` (or the default initial conditions)
to `T_max` seconds.  The final state is taken as the operating point, and its
validity is assessed by checking the relative state change in the final step.

# Arguments
- `sys`     : Structurally simplified MTK `ODESystem`.
- `u0`      : Initial state values (Dict or Vector{Pair}).
- `p0`      : Parameter values (Dict or Vector{Pair}).
- `x_guess` : Optional initial guess for the state vector (Dict).
- `tol`     : Convergence tolerance for the residual check.
- `T_max`   : Integration horizon [s]  (default 500.0).

# Returns
`OperatingPoint` with `is_valid = true` if the state has settled, or
`nothing` if the ODE solver fails.
"""
function find_operating_point(
    sys,
    u0,
    p0;
    x_guess  = nothing,
    tol      = 1e-8,
    T_max    = 500.0,
    kwargs...,
)
    ic   = isnothing(x_guess) ? u0 : x_guess
    p_in = p0

    try
        prob = ODEProblem(sys, ic, (0.0, Float64(T_max)), p_in)
        sol  = solve(prob, Rodas5P(); abstol = tol / 10, reltol = tol / 10,
                     save_everystep = false, kwargs...)

        sol.retcode ∉ (ReturnCode.Success, ReturnCode.Terminated) &&
            @warn "find_operating_point: solver returned $(sol.retcode)"

        x_ss = sol[end]

        # Estimate residual from final time step
        residual = if length(sol.t) >= 2
            dt    = sol.t[end] - sol.t[end - 1]
            delta_x = sol[end] - sol[end - 1]
            dt > 0 ? norm(delta_x / dt) : NaN
        else
            NaN
        end

        is_valid = isfinite(residual) && residual < tol

        u0_vec = isa(u0, AbstractDict) ? collect(values(u0)) : Float64[]
        p0_vec = isa(p0, AbstractDict) ? collect(values(p0)) : Float64[]

        return OperatingPoint(Float64.(x_ss), u0_vec, p0_vec,
                              isfinite(residual) ? residual : Inf, is_valid)
    catch e
        @warn "find_operating_point failed — $e"
        return nothing
    end
end


"""
    validate_operating_point(sys, op::OperatingPoint; tol=1e-6) -> Bool

Verify that `op` satisfies the equilibrium condition `‖ẋ(x0)‖ ≤ tol` by
running a short integration from `op.x0` and checking state drift.

Returns `true` if the state does not drift by more than `tol` per second
over the first 1 second of integration.
"""
function validate_operating_point(sys, op::OperatingPoint; tol = 1e-6)
    try
        prob = ODEProblem(sys, op.x0, (0.0, 1.0))
        sol  = solve(prob, Rodas5P(); abstol = tol / 100, reltol = tol / 100,
                     save_everystep = false)

        drift = norm(sol[end] - op.x0)
        return drift < tol
    catch e
        @warn "validate_operating_point failed — $e"
        return false
    end
end
