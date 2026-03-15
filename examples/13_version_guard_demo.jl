# ============================================================
# Example 13: Version Guard Demo
# ============================================================
# Demonstrates: How src/core/versioning.jl protects the package from
# MTK API changes. Shows the version detection mechanism and the
# safe wrappers for structural_simplify, complete, and ODEProblem
# construction.
#
# This example is primarily for developers and maintainers to verify
# that version guards work correctly on their installed MTK version.
#
# Learning goals:
#   - Understanding the MTK version compatibility strategy.
#   - How to use safe_structural_simplify, safe_complete, safe_ode_problem.
#   - How to add new version guards for future MTK API changes.
#
# Addresses: Gap G6 (version stability), Research Question RQ6.
# ============================================================

using PowerSystemMultiphysics
using ModelingToolkit

# This runs without any TODO dependencies — it demonstrates existing core functionality.

info = PowerSystemMultiphysics.mtk_version_info()
println("Installed ModelingToolkit version: ", info.version)
println("Major version: ", info.major)

if info.major >= 9
    println("Using MTK 9 API path (complete, @mtkmodel, etc.)")
else
    println("WARNING: MTK < 9 detected. Some features may not work.")
end

# Demonstrate safe wrappers on a trivial system
@variables t x(t)
@named trivial = ODESystem([ModelingToolkit.D(x) ~ -x], t; name=:trivial)
simplified = PowerSystemMultiphysics.safe_structural_simplify(trivial)
println("safe_structural_simplify: OK ($(length(equations(simplified))) equations)")

println("Example 13: version_guard_demo — RUNNABLE")
