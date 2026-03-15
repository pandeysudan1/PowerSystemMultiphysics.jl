# ============================================================
# file: src/causal/pde/mol_discretization.jl
# purpose: Generic method-of-lines (MOL) discretization helpers.
# milestone: M4
# ============================================================

"""
    uniform_grid(L, N) -> Vector{Float64}

Return `N` cell-center positions uniformly spaced on `[0, L]`:

`x_i = (i - 0.5) * L / N`
"""
function uniform_grid(L::Real, N::Integer)::Vector{Float64}
    N > 0 || throw(ArgumentError("N must be positive, got $N"))
    dx = L / N
    return [(i - 0.5) * dx for i in 1:N]
end

"""
    cell_width(L, N) -> Float64

Return the uniform cell width `dx = L / N`.
"""
@inline function cell_width(L::Real, N::Integer)::Float64
    N > 0 || throw(ArgumentError("N must be positive, got $N"))
    return L / N
end

"""
    central_diff_matrix(N, dx) -> Matrix{Float64}

Return the `N x N` first-derivative matrix using central differences in
the interior and one-sided differences at the boundaries.
"""
function central_diff_matrix(N::Integer, dx::Real)::Matrix{Float64}
    N >= 2 || throw(ArgumentError("N must be at least 2, got $N"))
    D1 = zeros(Float64, N, N)
    for i in 1:N
        if i == 1
            D1[i, 1] = -1.0 / dx
            D1[i, 2] = 1.0 / dx
        elseif i == N
            D1[i, N - 1] = -1.0 / dx
            D1[i, N] = 1.0 / dx
        else
            D1[i, i - 1] = -1.0 / (2 * dx)
            D1[i, i + 1] = 1.0 / (2 * dx)
        end
    end
    return D1
end

"""
    upwind_diff_matrix(N, dx; direction=:forward) -> Matrix{Float64}

Return a first-order upwind difference matrix.
"""
function upwind_diff_matrix(
    N::Integer,
    dx::Real;
    direction::Symbol = :forward,
)::Matrix{Float64}
    N >= 2 || throw(ArgumentError("N must be at least 2, got $N"))
    D1 = zeros(Float64, N, N)
    if direction == :forward
        for i in 1:N
            if i < N
                D1[i, i] = -1.0 / dx
                D1[i, i + 1] = 1.0 / dx
            end
        end
    elseif direction == :backward
        for i in 1:N
            if i > 1
                D1[i, i - 1] = -1.0 / dx
                D1[i, i] = 1.0 / dx
            end
        end
    else
        throw(ArgumentError("direction must be :forward or :backward, got $direction"))
    end
    return D1
end

"""
    mol_boundary_vector(N, dx, left_value, right_value) -> Vector{Float64}

Return the source-term correction for a centered first derivative with
Dirichlet boundary values on the left and right.
"""
function mol_boundary_vector(
    N::Integer,
    dx::Real,
    left_value::Real,
    right_value::Real,
)::Vector{Float64}
    N >= 2 || throw(ArgumentError("N must be at least 2, got $N"))
    src = zeros(Float64, N)
    src[1] += left_value / (2 * dx)
    src[N] -= right_value / (2 * dx)
    return src
end
