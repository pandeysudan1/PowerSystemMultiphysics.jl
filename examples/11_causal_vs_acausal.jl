# ============================================================
# Example 11: Causal vs. Acausal Comparison
# ============================================================
# Demonstrates: Side-by-side comparison of causal (signal-flow) and
# acausal (port-based) implementations of the same SMIB-hydro system.
# This is the central scientific experiment of the paper.
#
# Metrics compared:
#   - Number of user-written equations.
#   - DAE index before and after structural_simplify.
#   - Initialization effort (number of Newton iterations).
#   - Simulation time.
#   - Trajectory accuracy (they should produce identical results).
#
# Learning goals:
#   - Practical differences between the two modeling paradigms.
#   - When to prefer one over the other.
#   - How MTK unifies both under the same simulation backend.
#
# Benchmark connection: Tests Hypothesis H1 and research question RQ2.
# ============================================================

using PowerSystemMultiphysics
using OrdinaryDiffEq
using Plots

# TODO (M4+M5): Implement when both causal and acausal SMIB models exist.
#
# # Causal model
# causal_sys = smib_hydro_causal(; H=5.0, T_w=1.0)
# # Acausal model
# acausal_sys = smib_hydro_system(; H=5.0, T_w=1.0)
#
# # Compare equation counts
# println("Causal equations: ", length(equations(causal_sys)))
# println("Acausal equations (pre-simplify): ", length(equations(acausal_sys)))
# println("Acausal equations (post-simplify): ",
#          length(equations(structural_simplify(acausal_sys))))
#
# # Compare trajectories
# for (name, sys) in [("causal", causal_sys), ("acausal", acausal_sys)]
#     prob = ODEProblem(structural_simplify(sys), ..., (0.0, 30.0), ...)
#     sol = @timed solve(prob, Rodas5P(); reltol=1e-8)
#     println("$name: $(sol.time) s")
# end

println("Example 11: causal_vs_acausal — TODO (M4+M5)")
