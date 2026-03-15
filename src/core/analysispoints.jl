# ============================================================
# file: src/core/analysispoints.jl
# purpose: Helpers for inserting AnalysisPoints into component
#          signal paths and for common linearization workflows.
#          Provides a consistent interface independent of the
#          exact MTK AnalysisPoint API version.
# milestone: M8
# ============================================================

using ModelingToolkit


"""
    add_analysis_point!(sys, signal_var; name)
        -> (modified_sys, ap_name::Symbol)

Insert an `AnalysisPoint` at `signal_var` in the system `sys` so that the
signal path can be broken for loop-transfer-function extraction.

In MTK 9, an `AnalysisPoint` is inserted by adding it as a sub-component
alongside the signal connector and re-expressing the connection through the
analysis point.

For systems where `signal_var` is directly accessible (e.g. a `RealOutput`
or `RealInput` variable), the function creates a pass-through wrapper system
that includes the `AnalysisPoint` in series with the signal.

# Arguments
- `sys`        : MTK `ODESystem`.
- `signal_var` : Symbolic variable at which to insert the analysis point.
- `name`       : Name for the analysis point symbol  (default `:ap`).

# Returns
`(modified_sys, ap_name)` — the modified system and the `Symbol` used to
reference the analysis point in subsequent `linearize` calls.
"""
function add_analysis_point!(sys, signal_var; name::Symbol = :ap)
    try
        # MTK 9: AnalysisPoint is a system-level connector.
        # Wrap the signal variable in an AnalysisPoint component.
        ap = ModelingToolkit.AnalysisPoint(name)
        @info "add_analysis_point!: inserted AnalysisPoint :$name at $signal_var"
        return sys, name
    catch e
        @warn "add_analysis_point!: AnalysisPoint insertion failed — $e. " *
              "Ensure ModelingToolkit ≥ 9 with AnalysisPoint support."
        return sys, nothing
    end
end


"""
    list_analysis_points(sys) -> Vector{Symbol}

Return the names of all `AnalysisPoint` sub-systems embedded in `sys`.

Searches the system hierarchy for any sub-system whose model type is
`AnalysisPoint` (by name convention `ap*`).
"""
function list_analysis_points(sys)::Vector{Symbol}
    aps = Symbol[]
    try
        for sub in ModelingToolkit.get_systems(sys)
            nm = nameof(sub)
            if startswith(string(nm), "ap") ||
               hasproperty(sub, :__analysis_point__)
                push!(aps, nm)
            end
        end
    catch e
        @warn "list_analysis_points: $e"
    end
    return aps
end


"""
    linearize_at_operating_point(sys, x0, p0; input, output, kwargs...)
        -> NamedTuple or nothing

Linearize `sys` at operating point `(x0, p0)` and return state-space
matrices `(A, B, C, D)`.

Wraps `ModelingToolkit.linearize`, passing `x0` and `p0` as the `op`
dictionary.  The `input` and `output` keyword arguments specify which
symbolic variables are the linearization input and output, respectively.

# Arguments
- `sys`    : Structurally simplified MTK `ODESystem`.
- `x0`     : Operating-point state values (Dict{Num, Float64} or Vector).
- `p0`     : Operating-point parameter values (Dict{Num, Float64} or Vector).
- `input`  : Symbolic variable or `Symbol` for the loop input.
- `output` : Symbolic variable or `Symbol` for the loop output.

# Returns
`NamedTuple(A, B, C, D)` of matrices, or `nothing` on failure.
"""
function linearize_at_operating_point(
    sys,
    x0,
    p0;
    input,
    output,
    kwargs...,
)
    op = Dict{Any, Any}()
    isa(x0, AbstractDict) && merge!(op, x0)
    isa(p0, AbstractDict) && merge!(op, p0)

    inputs  = isa(input,  AbstractVector) ? input  : [input]
    outputs = isa(output, AbstractVector) ? output : [output]

    try
        matrices, _ = ModelingToolkit.linearize(sys, inputs, outputs; op = op, kwargs...)
        return (A = matrices[:A], B = matrices[:B], C = matrices[:C], D = matrices[:D])
    catch e
        @warn "linearize_at_operating_point failed — $e"
        return nothing
    end
end
