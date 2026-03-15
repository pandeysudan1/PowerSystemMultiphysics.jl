# Novelty Claims

This section articulates what is genuinely new about PowerSystemMultiphysics.jl relative to the existing landscape of power system simulation tools and Julia packages.

## Primary Novelty Claims

**N1 — Unified Causal/Acausal Component Library**
No existing Julia package (or any open-source tool, to our knowledge) provides side-by-side causal and acausal implementations of the same power system components within a single, unified framework. PowerSystemMultiphysics.jl is the first to systematically implement this duality, enabling controlled experimental comparisons of the two paradigms on identical physical systems.

**N2 — Multiphysics Composition via MTK Symbolic Algebra**
The package is the first Julia framework to compose hydraulic (PDE/ODE), mechanical (ODE), and electrical (DAE) subsystems symbolically through MTK connector patterns. Previous work either hard-codes the physics or couples simulators numerically at the boundary. Our approach allows the full coupled system to be structurally simplified, analyzed, and linearized as a single symbolic object.

**N3 — PDE-to-Component Integration via Method of Lines**
We provide the first systematic treatment of penstock water hammer as a spatially-discretized PDE component that can be connected to MTK component networks. The MOL-discretized pipeline exposes the same port interface as a lumped-parameter pipe, enabling transparent substitution and convergence studies.

**N4 — Control-Ready Symbolic Linearization**
By embedding `AnalysisPoint` connectors in all components, we provide a systematic workflow for extracting transfer functions and state-space representations from multiphysics models without manual linearization. This fills a gap identified in G4 of the gap map — existing component libraries are not designed with this capability in mind.

**N5 — Reproducible Benchmark Suite**
The package ships with a formal benchmark registry (B1–B6) with pinned reference data, enabling other researchers to validate their models against the same cases. This addresses the reproducibility gap (G7) and provides a foundation for future comparative studies.

## Boundary of Claims

We do not claim:
- To be faster than commercial tools for large-scale grid simulation (e.g., PSS/E, PowerFactory).
- To replace PowerSimulationsDynamics.jl for production grid studies.
- To provide validated models for all standard IEEE component types (that is future work).
- Novelty in the underlying mathematical methods (MTK, MOL, AnalysisPoints are existing techniques).

The novelty lies in the **systematic assembly, comparison infrastructure, and unified design** of the component library for research purposes.
