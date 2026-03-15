# ============================================================
# Example 04: Hydro Turbine ODE Model
# ============================================================
# Demonstrates: Causal ODE model of the simplified nonlinear hydro turbine
# with elastic water column (water starting time T_w).
#
# Physical scenario:
#   Gate step response: gate opening G goes from 0.9 → 1.0 pu at t=0.
#   Observe the initial undershoot in Pm (due to water inertia)
#   followed by recovery — the classic "non-minimum phase" response.
#
# Learning goals:
#   - How the water starting time T_w creates inverse response in hydro turbines.
#   - Why this makes governor design harder for hydro compared to thermal.
#   - How to use the causal turbine model as a standalone component.
#
# Benchmark connection: B3 (hydro turbine step response benchmark).
# ============================================================

using PowerSystemMultiphysics
using OrdinaryDiffEq
using Plots

# TODO (M4): Uncomment when turbine_models.jl is implemented.
#
# params = HydroTurbineParameters(At=1.1, D_turb=0.5, T_w=1.5)
# @named turbine = nonlinear_hydro_turbine(; params=params)
# prob = ODEProblem(structural_simplify(turbine),
#                   [turbine.q => 0.9],
#                   (0.0, 10.0),
#                   [turbine.G => 1.0, turbine.h => 1.0, turbine.omega => 0.0])
# sol = solve(prob, Tsit5(); reltol=1e-8)
# plot(sol, idxs=[turbine.Pm]; label="Mechanical power Pm [pu]",
#      xlabel="Time [s]", title="Hydro turbine step response (T_w=$(params.T_w)s)")
# hline!([1.0 * 1.1]; label="Steady state", linestyle=:dash)

println("Example 04: hydro_turbine_ode — TODO (M4)")
