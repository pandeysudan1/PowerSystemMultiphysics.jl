# ============================================================
# Example 06: Water Hammer PDE (Method of Lines)
# ============================================================
# Demonstrates: MOL-discretized water hammer model for a simple
# reservoir-pipe-valve system. Compares the MOL solution to the
# analytical Joukowsky formula for instantaneous valve closure.
#
# Physical scenario:
#   Reservoir head H_res = 300m, pipe L=500m, a=1200 m/s, diameter D=2m.
#   Valve closes instantaneously at t=0. Observe the pressure wave
#   propagating back to the reservoir and reflecting.
#
# Learning goals:
#   - How to set up a MOL-discretized PDE as an MTK ODESystem.
#   - Effect of spatial discretization (N) on accuracy and cost.
#   - Validation against the Joukowsky analytical formula.
#
# Benchmark connection: B4.
# ============================================================

using PowerSystemMultiphysics
using OrdinaryDiffEq
using Plots

# TODO (M4): Implement waterhammer_mol and joukowsky_reference.
#
# for N in [10, 20, 50]
#     params = WaterHammerParameters(L=500.0, a=1200.0, D=2.0, f=0.02, N=N)
#     @named sys = waterhammer_mol(params)
#     ...
# end
# ref = joukowsky_surge_reference(L=500.0, a=1200.0, Q0=30.0, A=π)
# plot(ref.t, ref.H_valve; label="Joukowsky (analytical)")

println("Example 06: water_hammer_pde — TODO (M4)")
