# API Reference

This page will be auto-populated by Documenter.jl from docstrings in the source code.
During early development (Milestones M1–M3), this page lists the planned public API.

## Core Types

```@docs
AbstractPowerSystemComponent
AbstractCausalComponent
AbstractAcausalComponent
ComponentParameters
SwingParameters
HydroTurbineParameters
GovernorIEEEG1Parameters
PenstockParameters
WaterHammerParameters
```

## Core Utilities

```@docs
water_starting_time
joukowsky_surge
per_unit
from_per_unit
rmse
normalize_to_range
```

## Versioning

```@docs
mtk_version_info
safe_structural_simplify
safe_complete
safe_ode_problem
```

## Initialization (M6)

```@docs
sequential_initialization
powerflow_warmstart
homotopy_initialization
guess_propagation
```

## Benchmark Registry (M7)

```@docs
BenchmarkCase
register_benchmark!
list_benchmarks
get_benchmark
run_benchmark
run_all_benchmarks
compare_to_reference
```

## Control (M8)

```@docs
OperatingPoint
linearize_system
compute_eigenvalues
frequency_sweep
find_operating_point
validate_operating_point
insert_governor_ap
insert_avr_ap
get_loop_transfer_function
linearize_at_operating_point
```
