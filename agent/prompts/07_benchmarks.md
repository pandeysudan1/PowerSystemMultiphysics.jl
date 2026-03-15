# Prompt 07 — Benchmarks and Validation (Milestone M7)

## Task

Design and run a benchmark suite that validates package models against established reference cases and documents computational performance.

## Benchmark Cases

| ID | System | Reference | Metric |
|----|--------|-----------|--------|
| B1 | SMIB classical swing | Anderson & Fouad (1977) | δ(t), ω(t) trajectory |
| B2 | IEEE 9-bus, 3-machine | Kundur (1994) | Frequency nadir, settling time |
| B3 | Hydro turbine step response | IEEE Std 1207-2011 | Head/flow transient |
| B4 | Water hammer, reservoir-pipe | Wylie & Streeter | Pressure wave propagation |
| B5 | Governor frequency response | PSS/E IEEEG1 model | Transfer function Bode plot |
| B6 | Multiphysics hydro-grid | Internal benchmark | Coupled transient response |

## Deliverables

- `src/benchmarks/benchmark_registry.jl` with `BenchmarkCase` struct and registry.
- `src/benchmarks/reference_cases.jl` with reference data loaders.
- `src/benchmarks/benchmark_utils.jl` with comparison and plotting utilities.
- `results/benchmarks/` populated with JSON result files.
- `results/figures/` with benchmark comparison plots.
- Tests in `test/test_benchmarks.jl`.
- Update `paper/notes/milestone_log.md`.
