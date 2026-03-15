# Problem Statement

## The Fragmentation of Power System Component Modeling

Power system dynamics simulation has long suffered from a fragmentation of modeling tools, mathematical abstractions, and physical domain representations. Existing commercial tools such as PSS/E and PowerFactory treat the power network as the primary modeling substrate and represent electromechanical components (generators, governors, turbines) through pre-coded parameterized blocks. This approach is efficient for large-scale grid studies but severely limits the ability to integrate novel component designs, custom physical models, or multiphysics couplings — for instance, the hydraulic penstock dynamics of a hydropower plant interacting with the electrical network during a transient.

Open-source alternatives, including PowerSimulationsDynamics.jl and OpenIPSL (Modelica-based), partially address this by providing editable component libraries. However, they focus primarily on the standard electromechanical ODE/DAE formulation and do not offer a unified treatment of distributed-parameter (PDE) models, alternative modeling paradigms (port-Hamiltonian/acausal), or systematic support for control-oriented linearization. The result is that researchers studying, for example, water hammer effects on grid frequency stability, must manually couple simulation environments — often with ad-hoc interfaces that are difficult to reproduce, validate, or extend.

The deeper problem is one of mathematical heterogeneity. Power system phenomena span:
- **Ordinary differential equations (ODEs)**: Swing dynamics, voltage regulators, speed governors.
- **Differential-algebraic equations (DAEs)**: Network balance constraints, stator algebraic equations.
- **Partial differential equations (PDEs)**: Penstock water hammer, pipeline pressure propagation.
- **Hybrid systems**: Protection relay logic, switching events, mode transitions.

No single existing Julia package unifies these formulations into a single, composable, symbolic component library. ModelingToolkit.jl (MTK) provides the symbolic infrastructure to do so — supporting causal and acausal modeling, structural simplification, initialization heuristics, and linearization — but the power systems domain has not yet produced a comprehensive, research-grade component library exploiting these capabilities.

## The Gap This Package Addresses

PowerSystemMultiphysics.jl aims to fill this gap by providing:
1. A taxonomy-driven, reusable component library covering ODE, DAE, PDE, and hybrid formulations.
2. Both causal (signal-flow) and acausal (port-based/energy-domain) implementations of the same physical components, enabling systematic comparison.
3. A Julia-native, open-source framework built on MTK 9, supporting symbolic structural simplification, automatic initialization, and AnalysisPoint-based linearization for control design.
4. Reproducible benchmark cases validated against established references.
5. A worked multiphysics case study demonstrating hydro turbine–network coupling.

The package targets researchers who need to develop, test, and compare novel component models within a rigorous computational environment, without sacrificing physical fidelity or control-design readiness.
