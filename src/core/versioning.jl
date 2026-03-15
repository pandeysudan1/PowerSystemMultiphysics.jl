# ============================================================
# file: src/core/versioning.jl
# purpose: Version-sensitive wrappers for ModelingToolkit and SciML APIs.
#          Isolates all version-specific call patterns so that the rest
#          of the package uses a stable internal interface regardless of
#          the installed MTK version (within the declared compat range).
# milestone: M1
# ============================================================

using ModelingToolkit: ModelingToolkit

# Detect MTK major version at load time
const MTK_VERSION = pkgversion(ModelingToolkit)
const MTK_MAJOR   = MTK_VERSION.major

# ------------------------------------------------------------------ #
#  M4 discovery: @mtkmodel module-scope requirements (MTK 9.84)       #
# ------------------------------------------------------------------ #
# When @mtkmodel is expanded inside a package module, the generated   #
# constructor function body references `D` (the Differential operator)#
# and `t` (the independent variable) by name lookup in the *enclosing*#
# module's namespace.  Neither is exported by ModelingToolkit 9.      #
#                                                                      #
# Required fix (added to PowerSystemMultiphysics.jl):                 #
#   const D = ModelingToolkit.D             # Differential(t_nounits) #
#   const t = ModelingToolkit.t_nounits     # canonical time variable #
#                                                                      #
# This is NOT needed when using @mtkmodel from a script that has      #
# `using ModelingToolkit` at the top level (since the REPL/script     #
# module already has access via ModelingToolkit's own module scope).   #
# It IS needed when using @mtkmodel inside a sub-module (package).    #
#                                                                      #
# Risk: if a future MTK version exports D and t, this will produce    #
# an "already defined" warning.  Monitor MTK changelog at each bump.  #
# ------------------------------------------------------------------ #

"""
    mtk_version_info() -> NamedTuple

Return a named tuple with the current ModelingToolkit version details.
Useful for diagnostic output and version-conditional behavior.
"""
function mtk_version_info()
    return (version=MTK_VERSION, major=MTK_MAJOR)
end

"""
    safe_structural_simplify(sys; kwargs...)

Version-aware wrapper around `structural_simplify`. Applies any necessary
keyword arguments or workarounds for the installed MTK version.

# Arguments
- `sys`: An `ODESystem` or `DAESystem` to simplify.
- `kwargs...`: Additional keyword arguments forwarded to `structural_simplify`.

# Returns
Simplified system.
"""
function safe_structural_simplify(sys; kwargs...)
    if MTK_MAJOR >= 9
        return ModelingToolkit.structural_simplify(sys; kwargs...)
    else
        # MTK 8 and earlier: different keyword arguments
        @warn "MTK version < 9 detected ($(MTK_VERSION)). " *
              "Some features may not work as expected. " *
              "Please upgrade to ModelingToolkit 9."
        return ModelingToolkit.structural_simplify(sys)
    end
end

"""
    safe_complete(sys)

Version-aware wrapper around `complete()` for acausal systems.
In MTK 9, `complete()` must be called on connector-based systems before
constructing a problem. This wrapper is a no-op for MTK < 9.

# Arguments
- `sys`: An `ODESystem` to complete.

# Returns
Completed system (or `sys` unchanged for older MTK).
"""
function safe_complete(sys)
    if MTK_MAJOR >= 9 && isdefined(ModelingToolkit, :complete)
        return ModelingToolkit.complete(sys)
    else
        return sys
    end
end

"""
    safe_ode_problem(sys, u0, tspan, p; kwargs...)

Version-aware wrapper for `ODEProblem` construction from an MTK system.
Applies `structural_simplify` if needed.

# Arguments
- `sys`: An `ODESystem`.
- `u0`: Initial condition vector or mapping.
- `tspan`: Time span tuple `(t0, tf)`.
- `p`: Parameter vector or mapping.
- `kwargs...`: Additional keyword arguments for `ODEProblem`.

# Returns
An `ODEProblem` ready for solving.
"""
function safe_ode_problem(sys, u0, tspan, p; kwargs...)
    simplified = safe_structural_simplify(sys)
    return SciMLBase.ODEProblem(simplified, u0, tspan, p; kwargs...)
end
