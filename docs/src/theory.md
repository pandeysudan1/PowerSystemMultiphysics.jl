# Theory Overview

## Mathematical Formulations

PowerSystemMultiphysics.jl is built on four classes of mathematical model:

### Ordinary Differential Equations (ODE)
Standard form: `dx/dt = f(x, u, t)`.
Used for: swing equation, speed governors, voltage regulators, simplified turbines.

### Differential-Algebraic Equations (DAE)
Form: `dx/dt = f(x, z, u, t)`, `0 = g(x, z, u, t)`.
Used for: generator + network (stator algebraic equations), bus power balance.
Handled by MTK's structural simplification and Pantelides algorithm.

### Partial Differential Equations (PDE)
Hyperbolic PDEs: water hammer, gas pipeline pressure propagation.
Discretized via method of lines (MOL) to produce high-dimensional ODE systems.

### Hybrid Systems
Continuous dynamics + discrete events (faults, breaker operations, relay triggers).
Handled via MTK symbolic discrete callbacks.

## Modeling Paradigms

### Causal (Signal-Flow)
Explicit input-output assignment. Components written as explicit ODEs/DAEs.
Close to textbook formulations and PSS/E block diagram models.

### Acausal (Port-Based / Energy-Domain)
Ports carry effort-flow variable pairs. No a priori causality assignment.
System equations assembled from connection topology. Enabled by MTK `@mtkmodel`.

## Physical Domains and Connectors

| Domain | Effort Variable | Flow Variable | Connector |
|--------|----------------|---------------|-----------|
| Hydraulic | Head H [m] | Flow Q [m³/s] | `HydraulicPort` |
| Mechanical | Angular velocity ω [rad/s] | Torque τ [N·m] | `RotationalPort` |
| Electrical | Voltage V [pu] | Current I [pu] | `ElectricalPin` |
| Thermal | Temperature T [K] | Heat flow Q̇ [W] | `ThermalPort` |
| Signal | — | — | `RealInput`, `RealOutput` |

For detailed mathematical background, see `research/taxonomy_models.md` and `research/causal_vs_acausal.md`.
