# Gap Map

This document maps identified research and tool gaps to the contributions of PowerSystemMultiphysics.jl.

## Gap Table

| Gap ID | Gap Name | Description | Current State of the Art | Package Contribution |
|--------|----------|-------------|--------------------------|----------------------|
| G1 | Unified component library | Power system component models are scattered across individual research papers, commercial tool databases, and incompatible open-source packages. No single Julia library provides a curated, reusable, well-documented collection covering ODE, DAE, and PDE formulations. | PSS/E (proprietary), OpenIPSL (Modelica, limited), PowerSimulationsDynamics.jl (ODE/DAE only) | `src/causal/` and `src/acausal/` provide a unified, composable component library in Julia |
| G2 | Causal vs. acausal comparison | Side-by-side implementations of the same physical component in both causal (signal-flow) and acausal (port-based) modeling paradigms are rare in the literature. Most tools commit to one paradigm exclusively, making systematic comparison impossible. | Modelica tools support both but are not Julia-native; no power-systems-specific comparison exists | Package implements both for all major components, with benchmark comparisons in `examples/` |
| G3 | Initialization | Initialization of coupled multiphysics systems (hydraulic + mechanical + electrical) is poorly treated. Most tools require manual specification of consistent initial conditions with limited diagnostic support when initialization fails. | MTK provides symbolic initialization, but no power-systems-specific strategies exist | `src/core/initialization.jl` provides domain-specific strategies with sequential, homotopy, and power-flow warm-start approaches |
| G4 | Control readiness | Power system component models are typically designed for simulation, not for control system design. Extracting linearized models, computing transfer functions, or inserting loop-breaking points requires manual reformulation. | ControlSystemsMTK.jl exists but no power-systems component library is designed to use it | `src/control/` and `ext/ControlSystemsExt.jl` provide AnalysisPoint-ready components and linearization wrappers |
| G5 | PDE-to-component integration | Distributed-parameter models (PDE, e.g., penstock water hammer) are typically implemented in separate simulation environments and coupled to system models via co-simulation interfaces, which introduce synchronization delays and limit symbolic analysis. | MethodOfLines.jl supports PDE discretization but is not integrated with power-systems component networks | `src/causal/pde/` implements MOL-discretized pipeline components with standard MTK port interfaces |
| G6 | Version stability | Julia's package ecosystem evolves rapidly. Major breaking changes in ModelingToolkit (v8→v9), OrdinaryDiffEq (v5→v6), and SciMLBase (v1→v2) have made previously published Julia power system code non-functional. No systematic approach to version-safe component design has been documented. | No existing package addresses this explicitly | `src/core/versioning.jl` provides version-sensitive wrappers; `Project.toml` pins exact compat bounds |
| G7 | Benchmark reproducibility | Power system simulation papers rarely provide reproducible benchmark cases with pinned software versions, reference data, and automated comparison scripts. This makes it difficult to validate new models against published results. | IEEE benchmark systems exist but are not provided as executable Julia code | `src/benchmarks/` provides a formal benchmark registry with reference data, automated comparison, and pinned `Manifest.toml` |

## Gap Priority

For the journal article, gaps G1, G2, and G4 are the primary contributions (addressed by design decisions). Gaps G3, G5, G6, and G7 are secondary contributions (addressed by specific framework features). All seven gaps are referenced in the introduction and discussed in the framework design section.

## Relationship to Research Questions

| Gap | Primary RQ |
|-----|-----------|
| G1 | RQ1 (taxonomy), RQ2 (causal vs. acausal) |
| G2 | RQ2 |
| G3 | RQ3 |
| G4 | RQ5 |
| G5 | RQ4 |
| G6 | RQ6 |
| G7 | RQ7 |
