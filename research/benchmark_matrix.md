# Benchmark Matrix

## Purpose

This document defines the proposed benchmark cases for validation of PowerSystemMultiphysics.jl models. Each benchmark is characterized by the physical system, the reference data source, the validation metric, and the models being tested.

## Benchmark Case Table

| ID | Name | Physical System | Reference | Model Types | Metric | Status |
|----|------|----------------|-----------|-------------|--------|--------|
| B1 | SMIB Classical Swing | Single machine infinite bus, classical model (δ, ω) | Anderson & Fouad (1977), Example 2.6 | ODE causal (swing_equation.jl) | δ(t), ω(t) trajectory; settling time | Planned |
| B2 | 3-Machine 9-Bus | IEEE 9-bus system, 3 generators, 3-phase fault | Kundur (1994), Example 12.6 | ODE/DAE causal (generator_network_dae.jl) | Frequency nadir, critical clearing time | Planned |
| B3 | Hydro Turbine Step | Hydro turbine + IEEEG1 governor, gate step response | IEEE Std 1207-2011 | ODE causal (turbine_models.jl, governor_models.jl) | P_m(t) trajectory, overshoot, settling time | Planned |
| B4 | Water Hammer | Reservoir-pipe-valve, instantaneous valve closure | Wylie & Streeter (1993), Example 3.1 | PDE causal (waterhammer_models.jl, mol_discretization.jl) | Pressure head at valve vs. time; Joukowsky surge | Planned |
| B5 | Governor Bode Plot | IEEEG1 hydro governor, open-loop frequency response | IEEE Working Group (1992) | ODE causal + linearization (control/) | Gain/phase vs. frequency; compare to analytical TF | Planned |
| B6 | Hydro-Grid Coupled | Full hydro plant (penstock + turbine + governor + generator) connected to infinite bus | Internal (no standard reference) | Acausal assembly (smib_hydro.jl) | Coupled P(t), ω(t), H(t) response to load step | Planned |
| B7 | Surge Tank Oscillation | Hydro plant with open surge tank, load rejection transient | Chaudhry (2014), Chapter 8 | Acausal (surge_tank.jl + pipe.jl + reservoir.jl) | Surge tank level oscillation period and damping | Planned |
| B8 | Inverter-Based Resource | Grid-following inverter, voltage/frequency droop | EPRI Report (placeholder) | ODE causal (ibg_test_system.jl) | Active/reactive power tracking | Planned |

## Benchmark Acceptance Criteria

For each benchmark, the implementation is considered validated when:
1. **Trajectory match**: The simulated trajectory matches reference data within 5% RMSE (or within stated tolerance if reference has its own uncertainty).
2. **Key indicators match**: Settling time, overshoot, nadir values match reference within 3%.
3. **Reproducibility**: The benchmark can be re-run on a clean Julia environment using only `Manifest.toml` and `scripts/benchmark_all.jl`.
4. **Solver robustness**: The benchmark completes without solver warnings (step size rejections, instability) using default solver settings.

## Data Sources

Reference data for each benchmark will be stored in:
- `data/raw/B<N>_<name>/` — raw reference data (CSV, or analytically computed).
- `data/processed/B<N>_<name>/` — processed comparison arrays.
- `results/benchmarks/B<N>_results.json` — automated comparison results.
- `results/figures/benchmark_B<N>.pdf` — comparison plots.

## Future Benchmarks (Not in v0.1)

- Large-scale European grid frequency dynamics (UCTE incident data).
- Wind turbine aeroelastic-electrical coupling.
- Battery energy storage thermal-electrical coupling.
- Gas pipeline compressor station.
