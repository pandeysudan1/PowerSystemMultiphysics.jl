# ============================================================
# file: src/causal/hybrid/surrogate_wrappers.jl
# purpose: Wrapper infrastructure for embedding data-driven surrogate
#          models (neural networks, look-up tables, polynomial fits)
#          as causal components within an MTK ODESystem.
# milestone: M4
# ============================================================

using ModelingToolkit
using Symbolics: @register_symbolic


# ------------------------------------------------------------------ #
#  Module-level registries                                            #
# ------------------------------------------------------------------ #

const _SURROGATE_REGISTRY = Dict{Int, Function}()
const _LOOKUP_XS_REGISTRY = Dict{Int, Vector{Float64}}()
const _LOOKUP_YS_REGISTRY = Dict{Int, Vector{Float64}}()

const _surrogate_id_counter = Ref(0)
const _lookup_id_counter    = Ref(0)


# Registered symbolic wrappers — must be defined at module scope so
# MTK can include them in symbolic expressions and Jacobian generation.

"""Internal dispatch: evaluate surrogate function stored in registry."""
function _call_surrogate(id::Integer, x::Real)::Real
    return _SURROGATE_REGISTRY[Int(id)](x)
end
@register_symbolic _call_surrogate(id::Integer, x::Real)


"""Internal dispatch: piecewise-linear lookup table interpolation."""
function _lookup_interp(id::Integer, x::Real)::Real
    xs = _LOOKUP_XS_REGISTRY[Int(id)]
    ys = _LOOKUP_YS_REGISTRY[Int(id)]
    i  = searchsortedfirst(xs, x)
    i <= 1         && return ys[1]
    i > length(xs) && return ys[end]
    frac = (x - xs[i - 1]) / (xs[i] - xs[i - 1])
    return ys[i - 1] + frac * (ys[i] - ys[i - 1])
end
@register_symbolic _lookup_interp(id::Integer, x::Real)


# ------------------------------------------------------------------ #
#  neural_surrogate_component                                         #
# ------------------------------------------------------------------ #

"""
    neural_surrogate_component(model_fn; name) -> ODESystem

Wrap a callable `model_fn(x::Real)::Real` as a purely algebraic MTK
component.

`model_fn` is registered in a module-level dictionary. Its integer key is
embedded in the symbolic equation via `_call_surrogate(id, u_in)`, which is
registered as a symbolic function so MTK can include it in the system.

**Variables**
- `u_in(t)` : Input signal
- `u_out(t)`: Output = `model_fn(u_in)` [algebraic]

**Limitation** Accepts a single scalar input. For multi-input models,
vectorise externally and wrap each scalar output separately.

# Example
```julia
my_net(x) = tanh(2x - 1)
sys = neural_surrogate_component(my_net; name = :net_block)
```
"""
function neural_surrogate_component(
    model_fn::Function;
    name    ::Symbol = :neural_surrogate,
)::ODESystem
    _surrogate_id_counter[] += 1
    id = _surrogate_id_counter[]
    _SURROGATE_REGISTRY[id] = model_fn

    @variables u_in(t) u_out(t)
    eqs = [u_out ~ _call_surrogate(id, u_in)]
    return ODESystem(eqs, t, [u_in, u_out], []; name = name)
end


# ------------------------------------------------------------------ #
#  lookup_table_component                                             #
# ------------------------------------------------------------------ #

"""
    lookup_table_component(x_data, y_data; name) -> ODESystem

Embed a 1-D piecewise-linear look-up table as a purely algebraic MTK
component.

`x_data` must be strictly increasing. Outputs are linearly interpolated for
interior queries and clamped to boundary values outside the range.

**Variables**
- `u_in(t)` : Query point (same units as `x_data`)
- `u_out(t)`: Interpolated output (same units as `y_data`) [algebraic]

# Example
```julia
xs = [0.0, 0.5, 1.0]
ys = [0.0, 0.8, 1.0]   # e.g. gate-opening vs. discharge curve
sys = lookup_table_component(xs, ys; name = :gate_curve)
```
"""
function lookup_table_component(
    x_data::AbstractVector{<:Real},
    y_data::AbstractVector{<:Real};
    name  ::Symbol = :lookup_table,
)::ODESystem
    length(x_data) >= 2 ||
        throw(ArgumentError("x_data must have at least 2 points"))
    length(x_data) == length(y_data) ||
        throw(ArgumentError("x_data and y_data must have the same length"))
    issorted(x_data) ||
        throw(ArgumentError("x_data must be non-decreasing"))

    _lookup_id_counter[] += 1
    id = _lookup_id_counter[]
    _LOOKUP_XS_REGISTRY[id] = collect(Float64, x_data)
    _LOOKUP_YS_REGISTRY[id] = collect(Float64, y_data)

    @variables u_in(t) u_out(t)
    eqs = [u_out ~ _lookup_interp(id, u_in)]
    return ODESystem(eqs, t, [u_in, u_out], []; name = name)
end
