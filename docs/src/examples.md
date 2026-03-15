# Examples Overview

All examples are in the `examples/` directory and can be run with:

```bash
julia --project examples/NN_name.jl
```

Or run all examples via:

```bash
julia --project scripts/run_examples.jl
```

## Example List

| File | Topic | Milestone | Status |
|------|-------|-----------|--------|
| `01_first_order_ode.jl` | First-order lag, lead-lag, washout filter | M4 | TODO |
| `02_swing_equation.jl` | Classical swing equation ODE | M4 | TODO |
| `03_smib_dae.jl` | SMIB with algebraic network constraint | M4 | TODO |
| `04_hydro_turbine_ode.jl` | Nonlinear hydro turbine step response | M4 | TODO |
| `05_governor_turbine_closed_loop.jl` | IEEEG1 governor + turbine feedback | M4 | TODO |
| `06_water_hammer_pde.jl` | MOL water hammer vs. Joukowsky formula | M4 | TODO |
| `07_acausal_smib_hydro.jl` | Acausal SMIB hydro assembly (B6) | M5 | TODO |
| `08_multiphysics_coupling.jl` | Four-domain demo (H+M+E+T) | M5 | TODO |
| `09_initialization_strategies.jl` | Sequential vs. homotopy init comparison | M6 | TODO |
| `10_benchmark_suite.jl` | Running and inspecting benchmarks B1–B8 | M7 | TODO |
| `11_causal_vs_acausal.jl` | Side-by-side paradigm comparison (H1, RQ2) | M4+M5 | TODO |
| `12_governor_frequency_response.jl` | Bode plot via MTK linearization (B5) | M8 | TODO |
| `13_version_guard_demo.jl` | MTK version compatibility demonstration | M1 | Runnable |
