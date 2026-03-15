# ============================================================
# file: src/benchmarks/reference_cases.jl
# purpose: Reference data loaders and analytical reference solutions
#          for each benchmark case. Provides both data-file-based
#          and analytically computed reference trajectories.
# milestone: M7
# ============================================================


"""
    smib_analytical_reference(; H, D, Pm, E_prime, V_inf, X_total,
                                delta0, omega0, tspan, dt)
        -> NamedTuple(t, delta, omega)

Compute a reference trajectory for the SMIB classical swing equation (B1)
using forward-Euler integration at time step `dt`.

The model is:
```
(2H) dω/dt = Pm − (E′V/X) sin δ − D ω
dδ/dt      = ω₀ ω
```

# Returns
`NamedTuple(t, delta, omega)` — time and state vectors.
"""
function smib_analytical_reference(;
    H        = 5.0,
    D        = 0.1,
    Pm       = 0.8,
    E_prime  = 1.05,
    V_inf    = 1.0,
    X_total  = 0.3,
    delta0   = smib_equilibrium_angle(0.8, 1.05, 1.0, 0.3),
    omega0   = 0.0,
    tspan    = (0.0, 10.0),
    dt       = 0.005,
)
    omega_0 = 2π * 50.0
    Pmax    = E_prime * V_inf / X_total

    t_vec = collect(tspan[1]:dt:tspan[2])
    N     = length(t_vec)
    delta = Vector{Float64}(undef, N)
    omega = Vector{Float64}(undef, N)

    delta[1] = delta0
    omega[1] = omega0

    for k in 1:(N - 1)
        Pe       = Pmax * sin(delta[k])
        d_omega  = (Pm - Pe - D * omega[k]) / (2 * H)
        d_delta  = omega_0 * omega[k]
        omega[k + 1] = omega[k] + dt * d_omega
        delta[k + 1] = delta[k] + dt * d_delta
    end

    return (t = t_vec, delta = delta, omega = omega)
end


"""
    joukowsky_surge_reference(; L, a, Q0, A, H0, t_close, tspan, dt)
        -> NamedTuple(t, H_valve)

Compute the analytical Joukowsky head surge at the valve (B4 reference).

For **instantaneous** closure (`t_close ≤ 0`), the head jumps by `ΔH` at
`t = 0` and reflects off the reservoir at `t = 2L/a`.  Multiple reflections
are modelled by superposition.

For **finite** closure time `t_close > 0`, the head ramps linearly to `ΔH`
over `[0, t_close]`, then follows the reflection sequence.

```
ΔH = a · Q0 / (g · A)       [Joukowsky head rise, m]
```

# Returns
`NamedTuple(t, H_valve)` — time and head at the valve [m].
"""
function joukowsky_surge_reference(;
    L       = 500.0,
    a       = 1200.0,
    Q0      = 10.0,
    A       = π * (0.5)^2 / 4,
    H0      = 100.0,
    t_close = 0.0,
    tspan   = (0.0, 5.0),
    dt      = 0.001,
)
    g      = G_GRAVITY
    delta_H = a * Q0 / (g * A)   # Joukowsky head rise [m]
    T_pipe  = 2 * L / a           # wave round-trip time [s]

    t_vec  = collect(tspan[1]:dt:tspan[2])
    H      = fill(H0, length(t_vec))

    for (k, tk) in enumerate(t_vec)
        if tk < 0
            continue
        end

        # Instantaneous closure: sum of step functions at reflection times
        if t_close <= 0
            # Count how many half-wave periods have elapsed
            n_full = floor(Int, tk / T_pipe)
            for j in 0:n_full
                t_on   = j * T_pipe
                sign_j = (-1)^j          # alternating sign from reflection
                if tk >= t_on
                    H[k] += sign_j * delta_H
                end
            end
        else
            # Finite closure: ramp from 0 to ΔH over t_close
            # Simplified: linear ramp at valve, same reflection pattern
            n_full = floor(Int, tk / T_pipe)
            for j in 0:n_full
                t_on   = j * T_pipe
                sign_j = (-1)^j
                if tk >= t_on
                    amp_j = min((tk - t_on) / max(t_close, dt), 1.0) * delta_H
                    H[k] += sign_j * amp_j
                end
            end
        end
    end

    return (t = t_vec, H_valve = H)
end


"""
    load_reference_csv(benchmark_id::String) -> Matrix{Float64} or nothing

Load reference data for benchmark `benchmark_id` from `data/raw/`.

The CSV file is expected at:
`<package_root>/data/raw/<benchmark_id>_reference.csv`

The first row is treated as a header and skipped.  Columns are `[time, var1,
var2, ...]`.  Missing or malformed files return `nothing` with a warning.

# Returns
`N × (1 + n_vars)` `Matrix{Float64}`, or `nothing` if the file is absent.
"""
function load_reference_csv(benchmark_id::String)
    data_path = joinpath(
        @__DIR__, "..", "..", "data", "raw", "$(benchmark_id)_reference.csv",
    )

    if !isfile(data_path)
        @warn "load_reference_csv: reference file not found — $data_path"
        return nothing
    end

    lines = readlines(data_path)
    # Skip header row if present (first row contains non-numeric characters)
    start = 1
    try
        parse.(Float64, split(strip(lines[1]), r"[,\s]+"))
    catch
        start = 2   # first line is a header
    end

    rows = Matrix{Float64}[]
    for line in lines[start:end]
        parts = split(strip(line), r"[,\s]+")
        isempty(parts) && continue
        try
            push!(rows, reshape(parse.(Float64, parts), 1, :))
        catch
            # skip malformed lines
        end
    end

    isempty(rows) && return nothing
    return vcat(rows...)
end
