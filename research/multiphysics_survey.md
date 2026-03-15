# Multiphysics Simulation Survey

## Definition

Multiphysics simulation refers to the simultaneous numerical treatment of physical phenomena governed by equations from different physical domains (electrical, mechanical, thermal, fluid, chemical, etc.) where these phenomena are coupled through shared state variables or boundary conditions.

## Coupling Patterns

### Monolithic Coupling
All equations (from all physical domains) are assembled into a single system and solved simultaneously. Pros: tight coupling, no synchronization lag, amenable to implicit solvers. Cons: large system, domain-specific solvers cannot be applied, stiff cross-domain coupling may cause numerical difficulties.

### Partitioned (Co-simulation) Coupling
Each physical domain is solved by a dedicated solver; information is exchanged at a communication boundary at each time step (or substep). Pros: can use best-in-class solver per domain. Cons: synchronization error, interface design complexity, stability restrictions on step size.

### Hierarchical Coupling
A system-level (coarse) model contains simplified representations of each domain. Detailed (fine) domain models are solved offline and embedded as surrogates or look-up tables. Common in real-time simulation (HIL).

## Relevant Multiphysics Combinations for Power Systems

| Domain 1 | Domain 2 | Interface Variable | Application |
|----------|----------|-------------------|-------------|
| Hydraulic | Mechanical | Turbine shaft torque T_t, speed ω | Hydropower |
| Mechanical | Electrical | Generator shaft torque T_e, speed ω | All rotating machines |
| Hydraulic | Thermal | Pipe wall temperature (cavitation risk) | Long-distance water transport |
| Electrical | Thermal | Joule heating, cable temperature | Cable ratings, thermal limits |
| Mechanical | Thermal | Bearing friction heat | Rotating machine reliability |
| Control | Electrical/Mechanical | Setpoints, measurements | All control loops |

## Multiphysics Simulation Frameworks

### General-Purpose
- **Modelica / OpenModelica**: Designed from the ground up for multiphysics acausal modeling. Bond graphs, electrical, hydraulic, thermal, mechanical libraries included. Widely used in automotive (Dymola) and aerospace.
- **COMSOL Multiphysics**: FEM-based, excellent for coupled PDE domains (thermal-structural, electromagnetic-fluid). Not suitable for system-level power dynamics.
- **Simscape (MATLAB)**: Physical modeling add-on to Simulink. Multi-domain acausal modeling with good control integration. Proprietary.

### Julia Ecosystem
- **ModelingToolkit.jl**: Symbolic multi-domain ODE/DAE/PDE modeling. The foundation of this package.
- **ModelingToolkitStandardLibrary.jl (MTKSL)**: Standard electrical, mechanical, thermal, fluid connectors and components.
- **MethodOfLines.jl**: PDE discretization by method of lines.
- **DifferentialEquations.jl / OrdinaryDiffEq.jl**: Numerical solvers for ODE/DAE/SDE.

## MTK-Based Multiphysics Workflow

The workflow for building a multiphysics system in MTK:
1. Define domain-specific connectors (port types).
2. Implement components using `@mtkmodel` with physical equations and exposed ports.
3. Compose components using `connect()` statements.
4. Call `structural_simplify()` to reduce the system.
5. Provide initial conditions and parameters.
6. Solve using an appropriate solver (`ODEProblem`, `DAEProblem`).
7. Extract linearized model at operating point if needed.

This package follows this workflow for all acausal assemblies in `src/acausal/assemblies/`.

## Key Challenges in Multiphysics Power System Simulation

1. **Time-scale separation**: Hydraulic transients (seconds to minutes), electrical transients (milliseconds), control dynamics (seconds). Stiff integrators or multi-rate schemes required.
2. **Initialization across domains**: Finding a consistent steady state requires solving coupled nonlinear equations from all domains simultaneously.
3. **Index of the combined DAE**: Coupling may increase the index of the DAE beyond index-1, requiring index reduction.
4. **Interface variable selection**: Effort/flow variable selection at domain boundaries (e.g., does the turbine impose torque or speed on the generator shaft?) affects numerical conditioning.
