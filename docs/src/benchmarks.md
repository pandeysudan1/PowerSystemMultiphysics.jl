# Benchmarks

PowerSystemMultiphysics.jl includes a formal benchmark registry for validation.
See `research/benchmark_matrix.md` for the full specification.

## Benchmark Cases

| ID | Name | Status |
|----|------|--------|
| B1 | SMIB Classical Swing (Anderson & Fouad) | Planned (M7) |
| B2 | 3-Machine 9-Bus System (Kundur) | Planned (M7) |
| B3 | Hydro Turbine Step Response (IEEE 1207) | Planned (M7) |
| B4 | Water Hammer, Reservoir-Pipe-Valve | Planned (M7) |
| B5 | Governor Bode Plot (open-loop TF) | Planned (M8) |
| B6 | SMIB Hydro Coupled Transient | Planned (M7) |
| B7 | Surge Tank Oscillation | Planned (M7) |
| B8 | Inverter-Based Resource | Planned (M7) |

## Running Benchmarks

```julia
using PowerSystemMultiphysics
results = run_all_benchmarks(; save_results=true)
```

Or from the command line:
```bash
julia --project scripts/benchmark_all.jl
```

## Acceptance Criteria

- Trajectory RMSE ≤ 5% relative to reference.
- Key metrics (settling time, overshoot) within 3% of reference.
- Fully reproducible via `Manifest.toml` pinning.
