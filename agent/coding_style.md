# Julia Coding Style Guide

## Formatting

- Indentation: **4 spaces** (no tabs).
- Line length limit: **92 characters**.
- Use `JuliaFormatter.jl` with the project's `.JuliaFormatter.toml` (to be added).
- One blank line between function definitions at module top level.
- Two blank lines between major sections within a file (separated by section comments).

## Module Structure

Every source file should begin with a header comment:

```julia
# ============================================================
# file: src/path/to/file.jl
# purpose: Short description of what this file defines.
# milestone: M<N>
# ============================================================
```

## Function Definitions

- Prefer short functions (< 30 lines). Split larger functions.
- Always include a return type annotation for public API functions where practical.
- Use keyword arguments for all parameters with physical meaning (avoids positional errors).
- Example:

```julia
"""
    swing_equation_ode(; H, D, Pm, name)

Construct an ODE-based swing equation model using ModelingToolkit.

# Arguments
- `H`: Inertia constant [s].
- `D`: Damping coefficient [pu].
- `Pm`: Mechanical power input [pu].
- `name`: Component name (Symbol).

# Returns
An `ODESystem` representing the swing equation.
"""
function swing_equation_ode(; H=5.0, D=0.1, Pm=1.0, name=:swing)
    # implementation
end
```

## ModelingToolkit Conventions

- Use `@mtkmodel` macro for acausal components (MTK 9 style).
- Use `@named` when instantiating components.
- Parameters: use `@parameters` with default values where possible.
- Variables: use `@variables` with units annotations in docstrings, not in the macro (for compat).
- Always call `structural_simplify` before constructing `ODEProblem`.
- Use `complete(sys)` as needed for MTK 9 acausal systems.

## Type Hierarchy

- Define abstract types in `src/core/types.jl`.
- Use `<:` dispatch for component-specific utilities.
- Avoid using `Any` types in struct fields for performance.

## Error Handling

- Use `@assert` for invariants that should never be violated in correct usage.
- Use `ArgumentError` for invalid user inputs.
- Use `@warn` for non-fatal issues (e.g., parameter out of typical range).
- Never use bare `error("string")` — use typed exceptions.

## Testing

- Every exported function has a test.
- Numerical comparisons use `isapprox(a, b; rtol=1e-6)`.
- Use `@testset "ComponentName" begin ... end` blocks.
- Test files mirror source structure: `test/test_core.jl` tests `src/core/`.

## Comments

- Use `#` comments for implementation notes.
- Use `##` section headers inside long files.
- Mathematical expressions in comments use LaTeX-like notation: `ω' = (Pm - Pe - D*ω) / (2H)`.
- Do not leave TODO comments in committed code — open an issue instead.
  (Exception: `# TODO (MN): ...` during active milestone development.)
