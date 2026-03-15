# ============================================================
# Example 03: SMIB DAE Model
# ============================================================
# Demonstrates: DAE formulation of a single-machine-infinite-bus (SMIB)
# system where the electrical power Pe is computed from the algebraic
# network equation, making it a true DAE (index-1).
#
# Physical scenario:
#   Classical generator connected to an infinite bus via a transmission
#   line. A three-phase fault is applied at t=1s and cleared at t=1.1s.
#
# Learning goals:
#   - Difference between ODE (explicit Pe) and DAE (algebraic Pe) formulations.
#   - How MTK structural_simplify handles the algebraic constraint.
#   - Fault simulation using discrete events.
#
# Benchmark connection: Relates to B1 and B2.
# ============================================================

using PowerSystemMultiphysics
using OrdinaryDiffEq
using Plots

# TODO (M4): Uncomment when generator_network_dae.jl is implemented.
#
# @named sys = smib_dae(; H=5.0, D=0.1, E_q=1.05, x_d=0.3, x_e=0.1, V_inf=1.0)
# prob = DAEProblem(structural_simplify(sys), ...)
# sol = solve(prob, DFBDF(); reltol=1e-8)

println("Example 03: smib_dae — TODO (M4)")
