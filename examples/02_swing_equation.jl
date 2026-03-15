# ============================================================
# Example 02: Classical Swing Equation
# ============================================================
# Demonstrates: Causal ODE implementation of the two-state swing equation
# (rotor angle delta, speed deviation omega) from swing_equation.jl.
#
# Physical scenario:
#   A synchronous generator with H=5s, D=0.1pu is perturbed from
#   steady state by a sudden load increase of ΔPe = 0.2pu.
#   We observe the damped rotor oscillation.
#
# Learning goals:
#   - Constructing an MTK ODESystem for electromechanical swing dynamics.
#   - Simulating a power system transient with OrdinaryDiffEq.
#   - Plotting the δ(t) and ω(t) trajectories.
#
# Benchmark connection: This is a warm-up for B1 (SMIB benchmark).
# ============================================================

using PowerSystemMultiphysics
using OrdinaryDiffEq
using Plots

# TODO (M4): Uncomment when swing_equation.jl is implemented.
#
# H = 5.0; D = 0.1; Pm = 1.0; Pe0 = 1.0; dPe = 0.2
# @named sys = swing_equation_ode(; H=H, D=D, Pm=Pm, omega_0=2π*50)
# # Set Pe as a step input at t=0
# prob = ODEProblem(structural_simplify(sys),
#                   [sys.delta => 0.5, sys.omega => 0.0],
#                   (0.0, 10.0), [sys.Pe => Pe0 + dPe])
# sol = solve(prob, Rodas5P(); reltol=1e-8)
# p1 = plot(sol, idxs=[sys.delta]; label="δ(t) [rad]", xlabel="Time [s]")
# p2 = plot(sol, idxs=[sys.omega]; label="ω(t) [pu]", xlabel="Time [s]")
# plot(p1, p2; layout=(2,1))

println("Example 02: swing_equation — TODO (M4)")
