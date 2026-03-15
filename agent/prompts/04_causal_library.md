# Prompt 04 — Causal Model Library (Milestone M4)

## Task

Implement the causal (signal-flow) model library in `src/causal/`. Each model should be a fully functional MTK `ODESystem` or `DAESystem` that can be simulated end-to-end.

## Models to Implement

### ODE Models (`src/causal/ode/`)
- `first_order_blocks.jl`: First-order lag, lead-lag, washout filter.
- `second_order_blocks.jl`: Second-order oscillator, two-pole filter.
- `swing_equation.jl`: Classical swing equation (δ, ω states).
- `governor_models.jl`: IEEEG1, simplified speed governor.
- `turbine_models.jl`: Hydro turbine (nonlinear, linear approximation).
- `load_models.jl`: ZIP load, frequency-dependent load.

### DAE Models (`src/causal/dae/`)
- `generator_network_dae.jl`: SMIB with network algebraic constraints.
- `algebraic_loadflow_blocks.jl`: Algebraic power balance equations.
- `constrained_components.jl`: Components with internal algebraic constraints.

### PDE Models (`src/causal/pde/`)
- `pipeline_models.jl`: 1D compressible pipeline (gas, water).
- `waterhammer_models.jl`: Water hammer (method of characteristics or MOL).
- `mol_discretization.jl`: Generic MOL discretization helper.

### Hybrid Models (`src/causal/hybrid/`)
- `switched_models.jl`: Mode-switching components.
- `events.jl`: Discrete event definitions (fault, breaker).
- `surrogate_wrappers.jl`: Placeholder for ML surrogate integration.

## Acceptance Criteria

- Each model: passes `structural_simplify`, constructs `ODEProblem`, solves without error.
- Unit tests in `test/test_causal_ode.jl`, `test/test_causal_dae.jl`, `test/test_causal_pde.jl`.
- At least one example per subsystem in `examples/`.
