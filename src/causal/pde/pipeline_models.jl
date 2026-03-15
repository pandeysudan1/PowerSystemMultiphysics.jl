# ============================================================
# file: src/causal/pde/pipeline_models.jl
# purpose: Causal hydraulic pipeline models.
# milestone: M4
# ============================================================

using ModelingToolkit

"""
    incompressible_pipeline_mol(params::PenstockParameters; H_in, H_out, name)
        -> ODESystem

Single-lumped rigid-column pipeline model.

The momentum balance follows the same normalization used by the acausal
`HydraulicPipe` component in this package:

`dQ/dt = (g*A/L) * (H_in - H_out) - K_f * Q * abs(Q)`

with

`K_f = f * L / (2 * g * D * A^2)`.
"""
function incompressible_pipeline_mol(
    params::PenstockParameters;
    H_in::Real = params.H0,
    H_out::Real = 0.0,
    name::Symbol = :incompressible_pipeline,
)::ODESystem
    g = G_GRAVITY
    K_f = params.f * params.L / (2 * g * params.D * params.A^2)

    @variables Q(t)
    eqs = [
        D(Q) ~ (g * params.A / params.L) * (H_in - H_out) - K_f * Q * abs(Q),
    ]
    return ODESystem(eqs, t; name = name)
end

"""
    elastic_pipeline_mol(params::WaterHammerParameters; H_in, H_out, Q_in, Q_out, A, name)
        -> ODESystem

Collocated method-of-lines discretization of the water-hammer equations on
`N = params.N` spatial cells.

States:
- `H[i](t)` for `i = 1:N`
- `Q[i](t)` for `i = 1:N`

Boundary values are imposed through ghost-cell substitutions using the
provided inlet/outlet head and flow values.
"""
function elastic_pipeline_mol(
    params::WaterHammerParameters;
    H_in::Real = 0.0,
    H_out::Real = 0.0,
    Q_in::Real = 0.0,
    Q_out::Real = 0.0,
    A::Real = pi * params.D^2 / 4,
    name::Symbol = :elastic_pipeline,
)::ODESystem
    params.N >= 2 || throw(ArgumentError("params.N must be at least 2"))

    g = G_GRAVITY
    dx = cell_width(params.L, params.N)
    friction_coeff = params.f / (2 * params.D * A)

    @variables H[1:params.N](t) Q[1:params.N](t)

    eqs = Equation[]
    for i in 1:params.N
        q_left = i == 1 ? Q_in : Q[i - 1]
        q_right = i == params.N ? Q_out : Q[i + 1]
        h_left = i == 1 ? H_in : H[i - 1]
        h_right = i == params.N ? H_out : H[i + 1]

        dQdx = (q_right - q_left) / (2 * dx)
        dHdx = (h_right - h_left) / (2 * dx)

        push!(eqs, D(H[i]) ~ -(params.a^2 / (g * A)) * dQdx)
        push!(eqs, D(Q[i]) ~ -g * A * dHdx - friction_coeff * Q[i] * abs(Q[i]))
    end

    return ODESystem(eqs, t; name = name)
end
