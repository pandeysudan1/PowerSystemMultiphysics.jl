# ============================================================
# file: src/control/linearization.jl
# purpose: Wrappers for MTK-based linearization of power system models.
#          Extracts state-space (A,B,C,D) matrices and provides
#          convenience functions for single-input-single-output (SISO)
#          transfer function extraction.
# milestone: M8
# ============================================================

using ModelingToolkit
using LinearAlgebra


"""
    linearize_system(sys, x0, p0; input_vars, output_vars, kwargs...)
        -> NamedTuple(A, B, C, D) or nothing

Linearize the MTK `ODESystem` `sys` at the operating point `(x0, p0)` and
return the state-space matrices `(A, B, C, D)`.

Wraps `ModelingToolkit.linearize`.  The operating point is the merge of `x0`
and `p0`, which may be `Dict{Num, Float64}`, `Vector{Pair}`, or empty.

# Arguments
- `sys`         : Structurally simplified MTK `ODESystem`.
- `x0`          : State values at operating point.
- `p0`          : Parameter values at operating point.
- `input_vars`  : Vector of symbolic variables treated as inputs (can be `[]`).
- `output_vars` : Vector of symbolic variables observed as outputs.
- `kwargs...`   : Forwarded to `ModelingToolkit.linearize`.

# Returns
`NamedTuple(A, B, C, D)` of `Matrix{Float64}` (real part only), or `nothing`
if linearization fails.

# Example
```julia
sys  = fault_on_off_smib()
ssys = structural_simplify(sys)
delta0 = smib_dae_equilibrium_angle(0.8, 1.05, 1.0, 0.25, 0.1)
x0  = Dict(ssys.delta => delta0, ssys.omega => 0.0)
p0  = Dict()
result = linearize_system(ssys, x0, p0;
    input_vars  = [],
    output_vars = [ssys.delta, ssys.omega])
eigvals(result.A)  # should be left-half-plane for stable operating point
```
"""
function linearize_system(
    sys,
    x0,
    p0;
    input_vars  = [],
    output_vars = [],
    kwargs...,
)
    op = Dict{Any, Any}()
    isa(x0, AbstractDict) && merge!(op, x0)
    isa(p0, AbstractDict) && merge!(op, p0)
    isa(x0, AbstractVector) && foreach(p -> push!(op, p), x0)
    isa(p0, AbstractVector) && foreach(p -> push!(op, p), p0)

    ins  = collect(input_vars)
    outs = collect(output_vars)

    try
        matrices, _ = ModelingToolkit.linearize(sys, ins, outs; op = op, kwargs...)
        return (
            A = real.(matrices[:A]),
            B = real.(matrices[:B]),
            C = real.(matrices[:C]),
            D = real.(matrices[:D]),
        )
    catch e
        @warn "linearize_system failed — $e"
        return nothing
    end
end


"""
    compute_eigenvalues(sys, x0, p0; kwargs...) -> Vector{ComplexF64}

Compute eigenvalues of the linearized system at `(x0, p0)`.

Uses `linearize_system` to obtain the A matrix, then `LinearAlgebra.eigvals`.
Eigenvalues with negative real parts indicate local stability.

# Returns
Sorted `Vector{ComplexF64}` (by real part, ascending), or `ComplexF64[]` on
failure.
"""
function compute_eigenvalues(sys, x0, p0; kwargs...)::Vector{ComplexF64}
    result = linearize_system(sys, x0, p0; input_vars = [], output_vars = [], kwargs...)
    isnothing(result) && return ComplexF64[]
    eigs = eigvals(result.A)
    return sort(eigs; by = real)
end


"""
    frequency_sweep(sys, x0, p0; freq_range, input_var, output_var, kwargs...)
        -> NamedTuple(omega, gain_dB, phase_deg) or nothing

Compute the frequency response `H(jω) = C(jωI − A)⁻¹B + D` from
`input_var` to `output_var` over `freq_range` [rad/s].

# Arguments
- `sys`        : Structurally simplified MTK `ODESystem`.
- `x0`, `p0`  : Operating point dicts.
- `freq_range` : Vector of angular frequencies [rad/s].
- `input_var`  : Single symbolic variable used as input.
- `output_var` : Single symbolic variable used as output.

# Returns
`NamedTuple(omega, gain_dB, phase_deg)` with vectors of the same length as
`freq_range`, or `nothing` if linearization fails.
"""
function frequency_sweep(
    sys,
    x0,
    p0;
    freq_range,
    input_var,
    output_var,
    kwargs...,
)
    result = linearize_system(
        sys, x0, p0;
        input_vars  = [input_var],
        output_vars = [output_var],
        kwargs...,
    )
    isnothing(result) && return nothing

    A, B, C, D = result.A, result.B, result.C, result.D
    n = size(A, 1)

    gain_dB   = Vector{Float64}(undef, length(freq_range))
    phase_deg = Vector{Float64}(undef, length(freq_range))

    for (k, ω) in enumerate(freq_range)
        H_jw        = C * ((im * ω * I(n) - A) \ B) + D
        gain_dB[k]  = 20 * log10(abs(H_jw[1, 1]) + eps())
        phase_deg[k] = rad2deg(angle(H_jw[1, 1]))
    end

    return (omega = collect(freq_range), gain_dB = gain_dB, phase_deg = phase_deg)
end
