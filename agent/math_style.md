# Mathematical Notation Conventions

## General Principles

All mathematical notation in this project (docstrings, comments, paper sections, research notes) follows a consistent convention to avoid ambiguity when the same symbol appears across different modeling domains.

## Variable Naming

| Quantity | Symbol | Units | Notes |
|----------|--------|-------|-------|
| Rotor angle | δ (`delta`) | rad | Machine electrical angle |
| Rotor speed deviation | ω (`omega`) | pu or rad/s | Deviation from synchronous speed |
| Synchronous speed | ω₀ (`omega_0`) | rad/s | 2π×50 or 2π×60 |
| Inertia constant | H | s | Machine-specific |
| Damping coefficient | D | pu | Per-unit damping |
| Mechanical power | Pₘ (`Pm`) | pu | Governor output |
| Electrical power | Pₑ (`Pe`) | pu | Air-gap power |
| Terminal voltage | V (or Vₜ) | pu | Complex or magnitude |
| Current | I | pu | Complex phasor |
| Frequency | f | Hz | System frequency |
| Hydraulic head | H (or h) | m | Hydro domain (context-dependent) |
| Flow rate | Q | m³/s | Volumetric flow |
| Pressure | p | Pa or pu | Fluid domain |
| Pipe length | L | m | Conduit length |
| Wave speed | a | m/s | Water hammer wave speed |

## Equation Style in Docstrings

Use inline LaTeX-like notation with Unicode where readable:

```
# Swing equation:
#   2H/ω₀ * dω/dt = Pₘ - Pₑ - D*ω
#   dδ/dt = ω
```

In paper sections (LaTeX), use:
```latex
\frac{2H}{\omega_0} \dot{\omega} = P_m - P_e - D\omega
```

## Subscript and Superscript Conventions

- Subscript `0`: steady-state or nominal value (e.g., V₀, ω₀).
- Subscript `ref`: reference or setpoint value.
- Subscript `d`, `q`: direct/quadrature axis components.
- Superscript `*`: complex conjugate.
- Superscript `ss`: steady-state value in initialization context.
- Prime `'`: derivative with respect to time (in text); use `d/dt` in code comments.

## Domain Separation

When the same letter is used in multiple physical domains, disambiguate with domain prefix:
- `el_V` or `V_el` — electrical voltage.
- `hy_H` or `H_hy` — hydraulic head.
- `mech_T` or `T_mech` — mechanical torque.

In MTK models, use explicit variable names (not single letters) to avoid shadowing:
```julia
@variables omega(t)    # rotor speed deviation [pu]
@variables delta(t)    # rotor angle [rad]
@variables head(t)     # hydraulic head [m]
@variables flow(t)     # volumetric flow [m³/s]
```

## Per-Unit Systems

All electrical quantities are in per-unit unless explicitly noted otherwise.
All hydraulic quantities are in SI units unless a per-unit hydraulic system is defined.
Document the base values used for any per-unit normalization in the component's docstring.

## Matrix and Vector Notation

- Column vectors: bold lowercase, e.g., **x**, **u**, **y**.
- Matrices: bold uppercase, e.g., **A**, **B**, **C**, **D**.
- State-space form: **ẋ** = **A****x** + **B****u**, **y** = **C****x** + **D****u**.
- Jacobian: **J** = ∂**f**/∂**x**.
