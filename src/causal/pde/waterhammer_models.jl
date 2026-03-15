# ============================================================
# file: src/causal/pde/waterhammer_models.jl
# purpose: Water-hammer model wrappers and references.
# milestone: M4
# ============================================================

using ModelingToolkit

"""
    waterhammer_mol(params::WaterHammerParameters; kwargs...) -> ODESystem

Convenience wrapper around [`elastic_pipeline_mol`](@ref).
"""
function waterhammer_mol(
    params::WaterHammerParameters;
    H_in::Real = 0.0,
    H_out::Real = 0.0,
    Q_in::Real = 0.0,
    Q_out::Real = 0.0,
    A::Real = pi * params.D^2 / 4,
    name::Symbol = :waterhammer_mol,
)::ODESystem
    return elastic_pipeline_mol(
        params;
        H_in = H_in,
        H_out = H_out,
        Q_in = Q_in,
        Q_out = Q_out,
        A = A,
        name = name,
    )
end

"""
    joukowsky_reference(params; delta_Q, t_closure=0.0, A, t_end, num_points)
        -> (t_vec, H_vec)

Return a simple analytical Joukowsky surge reference for valve closure.

For instantaneous closure (`t_closure <= 0`), the head jump is applied at
`t = 0`. For finite closure time, the reference ramps linearly to the final
Joukowsky head rise.
"""
function joukowsky_reference(
    params::WaterHammerParameters;
    delta_Q::Real,
    t_closure::Real = 0.0,
    A::Real = pi * params.D^2 / 4,
    t_end::Real = max(1.0, 2 * params.L / params.a),
    num_points::Integer = 200,
)
    num_points >= 2 || throw(ArgumentError("num_points must be at least 2"))

    delta_H = joukowsky_surge(1000.0, params.a, delta_Q, A)
    t_vec = collect(range(0.0, t_end; length = num_points))
    H_vec = similar(t_vec)

    if t_closure <= 0
        fill!(H_vec, delta_H)
    else
        for (k, tk) in pairs(t_vec)
            H_vec[k] = tk < t_closure ? delta_H * (tk / t_closure) : delta_H
        end
    end

    return (t_vec, H_vec)
end
