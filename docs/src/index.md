# PowerSystemMultiphysics.jl

Welcome to the documentation for **PowerSystemMultiphysics.jl** — a Julia package providing a unified, reusable library of multiphysics component models for power system dynamics simulation.

## Purpose

This package bridges the gap between fragmented domain-specific tools by providing a single Julia-native framework that supports:

- **Causal (signal-flow) models**: ODE, DAE, PDE, and hybrid formulations.
- **Acausal (port-based) models**: Multi-domain energy-domain modeling using ModelingToolkit connectors.
- **Control-ready design**: AnalysisPoint-based linearization for governor and AVR loop analysis.
- **Reproducible benchmarks**: Formal benchmark registry with pinned reference data.

## Quick Start

```julia
using Pkg
Pkg.add("PowerSystemMultiphysics")  # once registered
using PowerSystemMultiphysics
```

Run the bootstrap script to instantiate and precompile:
```bash
julia --project scripts/bootstrap.jl
```

## Package Structure

- `src/causal/` — Causal (signal-flow) ODE, DAE, PDE, and hybrid component models.
- `src/acausal/` — Acausal (port-based) connectors, components, and assemblies.
- `src/core/` — Type hierarchy, parameters, utilities, and version compatibility.
- `src/benchmarks/` — Formal benchmark registry and validation utilities.
- `src/control/` — Linearization, operating points, and AnalysisPoint wrappers.
- `examples/` — Worked examples demonstrating each major feature.
- `research/` — Research notes, gap analysis, taxonomy, and tool survey.
- `paper/` — LaTeX journal article manuscript.

## Navigation

- [Theory](theory.md) — Mathematical background and modeling paradigms.
- [API Reference](api.md) — Complete function and type documentation.
- [Examples](examples.md) — Worked simulation examples.
- [Benchmarks](benchmarks.md) — Validation benchmark cases.
- [Literature](literature.md) — Survey of related tools and references.
