# ============================================================
# file: src/core/utilities.jl
# purpose: General helper functions for the package. Includes
#          per-unit conversions, physical constant definitions,
#          and common mathematical utilities.
# milestone: M1
# ============================================================

# Physical constants and base values
const OMEGA_0_50HZ = 2π * 50.0   # Synchronous speed, 50 Hz system [rad/s]
const OMEGA_0_60HZ = 2π * 60.0   # Synchronous speed, 60 Hz system [rad/s]
const G_GRAVITY    = 9.81         # Gravitational acceleration [m/s²]

"""
    water_starting_time(L, Q0, H0, A) -> Float64

Compute the water starting time T_w for a hydraulic conduit.

T_w = L * Q₀ / (g * H₀ * A)

# Arguments
- `L`: Conduit length [m].
- `Q0`: Nominal volumetric flow [m³/s].
- `H0`: Nominal gross head [m].
- `A`: Conduit cross-sectional area [m²].

# Returns
Water starting time T_w in seconds.
"""
function water_starting_time(L::Real, Q0::Real, H0::Real, A::Real)::Float64
    return L * Q0 / (G_GRAVITY * H0 * A)
end

"""
    joukowsky_surge(rho, a, dQ, A) -> Float64

Compute the Joukowsky pressure surge from a sudden flow change.

ΔH = ρ * a * ΔQ / (g * ρ * A) = a * ΔQ / (g * A)

# Arguments
- `rho`: Fluid density [kg/m³].
- `a`: Wave speed [m/s].
- `dQ`: Change in volumetric flow [m³/s].
- `A`: Pipe cross-sectional area [m²].

# Returns
Pressure head surge ΔH in meters.
"""
function joukowsky_surge(rho::Real, a::Real, dQ::Real, A::Real)::Float64
    return a * abs(dQ) / (G_GRAVITY * A)
end

"""
    per_unit(value, base) -> Float64

Convert a physical quantity to per-unit by dividing by the base value.

# Arguments
- `value`: Physical value.
- `base`: Base (reference) value in the same units.

# Returns
Per-unit value.
"""
function per_unit(value::Real, base::Real)::Float64
    @assert base != 0 "Base value must be non-zero for per-unit conversion"
    return value / base
end

"""
    from_per_unit(pu_value, base) -> Float64

Convert a per-unit value back to physical units.

# Arguments
- `pu_value`: Per-unit value.
- `base`: Base (reference) value.

# Returns
Physical value.
"""
function from_per_unit(pu_value::Real, base::Real)::Float64
    return pu_value * base
end

"""
    rmse(a, b) -> Float64

Compute the root mean square error between two vectors.

# Arguments
- `a`: Reference vector.
- `b`: Comparison vector (same length as `a`).

# Returns
RMSE value.
"""
function rmse(a::AbstractVector, b::AbstractVector)::Float64
    length(a) == length(b) || throw(ArgumentError("Vectors must have equal length"))
    return sqrt(sum(abs2, a .- b) / length(a))
end

"""
    normalize_to_range(x, x_min, x_max) -> Float64

Normalize a value to [0, 1] given its expected range.

# Arguments
- `x`: Value to normalize.
- `x_min`: Minimum of the range.
- `x_max`: Maximum of the range.

# Returns
Normalized value in [0, 1].
"""
function normalize_to_range(x::Real, x_min::Real, x_max::Real)::Float64
    x_max > x_min || throw(ArgumentError("x_max must be greater than x_min"))
    return (x - x_min) / (x_max - x_min)
end
