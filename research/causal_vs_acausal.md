# Causal vs. Acausal Modeling

## Definitions

**Causal modeling** (signal-flow, block-diagram) assigns an explicit input-output direction to every variable in a model. Each block computes outputs from inputs according to a prescribed transfer relationship. The modeler decides which quantities are inputs, which are states, and which are outputs before the model is written. This paradigm maps directly to standard ODE/DAE solvers and control system block diagrams.

**Acausal modeling** (energy-domain, port-based, equation-based) makes no a priori assumption about which variable is input and which is output. Components expose *ports* characterized by conjugate variable pairs (effort e and flow f, or across and through variables). The system equations are assembled from the topology (connection graph), and the simulator determines causality during compilation (structural analysis). Modelica and MTK's `@mtkmodel` system are examples of acausal modeling environments.

## Comparison Table

| Criterion | Causal (Signal-Flow) | Acausal (Port-Based) |
|-----------|---------------------|---------------------|
| **Equation writing** | Explicit: user writes f(x,u,t) = 0 or dx/dt = f | Implicit: user writes physical laws, topology determines structure |
| **Connection** | Must match input/output types; algebraic loops require explicit breaking | Connect ports by variable pairing; no manual loop breaking |
| **Algebraic loops** | Must be resolved manually (e.g., fictitious states) | Resolved automatically by structural simplification |
| **Initialization** | User provides x₀; algebraic variables need consistent u₀ | Symbolic initialization system can search for consistent IC |
| **Multiphysics coupling** | Interface design is manual (unit conversion, causality assignment) | Natural through multi-domain port connectors |
| **Composability** | Good within one domain; cross-domain requires adapter blocks | Excellent; domain barriers crossed via connector types |
| **Control design** | Direct access to input/output structure; easy to add AnalysisPoints | AnalysisPoints require explicit signal connectors at desired loop points |
| **Simulation speed** | Often faster (fewer implicit equations) | May be slower due to larger implicit DAE before simplification |
| **Code readability** | Close to textbook ODE form | Close to physical schematic form |
| **Paradigm examples** | PSS/E, MATLAB/Simulink, PowerSimulationsDynamics.jl | Modelica/OpenModelica, Simscape, MTK @mtkmodel |
| **Julia/MTK support** | `ODESystem`, `@variables`, explicit equations | `@mtkmodel`, connectors, `connect()` |
| **Structural simplification** | Usually minimal (already explicit) | Often significant (index reduction, tearing) |
| **Model reuse** | Moderate (must rewire inputs/outputs for different contexts) | High (same component, different topologies) |

## When to Use Each Paradigm

### Use causal modeling when:
- The signal-flow structure is known and fixed.
- Control loop design is the primary goal.
- Fast simulation of large networks (N > 100 buses) is needed.
- The model will be validated against block-diagram references (PSS/E, SIMULINK).
- PDE components are being integrated (causal discretized PDEs fit ODE solvers directly).

### Use acausal modeling when:
- The component will be used in multiple configurations with different topologies.
- Multiphysics coupling across domains (hydraulic + mechanical + electrical) is required.
- Physical consistency (energy conservation, passivity) should be guaranteed structurally.
- Rapid system-level prototyping with changing topologies is needed.
- The model is intended as a reusable library component.

## In This Package

PowerSystemMultiphysics.jl implements both paradigms for all major components and provides a systematic comparison framework. The causal implementations live in `src/causal/` and use `@variables`, `@parameters`, and `ODESystem`/`DAESystem`. The acausal implementations live in `src/acausal/` and use `@mtkmodel`, connector types, and `connect()` statements. Assembly-level models in `src/acausal/assemblies/` demonstrate system-level composition in the acausal paradigm.
