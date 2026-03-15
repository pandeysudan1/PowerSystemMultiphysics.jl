# Research Questions

The following seven research questions guide the development of PowerSystemMultiphysics.jl and the associated journal article.

---

**RQ1 — Taxonomy**: What is a complete and consistent classification of mathematical model formulations (ODE, DAE, PDE, hybrid, stochastic, surrogate, port-Hamiltonian) used for power system component modeling, and how do they map to physical domains and modeling paradigms?

**RQ2 — Causal vs. Acausal**: For a given physical component (e.g., hydro turbine, synchronous generator), what are the systematic differences in model complexity, initialization effort, composability, and computational performance between causal (signal-flow) and acausal (port-based) implementations in a Julia/MTK framework?

**RQ3 — Initialization**: What initialization strategies are effective for coupled multiphysics systems where hydraulic, mechanical, and electrical subsystems must reach a simultaneous consistent steady state, and how can these be systematized within the MTK symbolic framework?

**RQ4 — PDE-to-System Integration**: How can distributed-parameter models (PDEs discretized via method of lines or method of characteristics) be integrated as components within a system-level ODE/DAE simulation without sacrificing numerical stability or physical interpretability?

**RQ5 — Control Readiness**: To what extent can symbolic linearization via MTK AnalysisPoints and ControlSystems.jl produce reliable transfer function representations for multiphysics components (e.g., hydro governor loop), and what are the limitations compared to frequency-domain measurements?

**RQ6 — Version Stability**: How can a Julia package be designed to remain functional and reproducible across breaking changes in major dependencies (ModelingToolkit, OrdinaryDiffEq, SciMLBase), and what patterns (versioning wrappers, compatibility guards) are most effective?

**RQ7 — Benchmarking**: What constitutes a sufficient and reproducible benchmark suite for validating a multiphysics power system component library, and how can open benchmark cases be defined that are both tractable and scientifically meaningful?
