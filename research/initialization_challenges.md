# Initialization Challenges in Coupled Multiphysics Systems

## Problem Statement

Finding consistent initial conditions for a multiphysics power system model is one of the most practically difficult steps in simulation setup. Unlike single-domain ODE models where initial states can be specified directly, coupled systems require that all state and algebraic variables simultaneously satisfy:
- The steady-state (equilibrium) equations of each physical domain.
- The coupling conditions at domain interfaces.
- Power flow constraints (for the electrical network).
- Control setpoints and integrator initial states.

Failure to provide consistent initial conditions results in large transient spikes at t=0, slow drift away from the intended operating point, or solver divergence.

## Initialization in Each Domain

### Electrical Domain
Requires a load flow solution. The standard approach:
1. Solve the power flow (Newton-Raphson) for bus voltages and angles.
2. Compute generator terminal conditions (P, Q, V, δ).
3. Back-calculate internal machine variables (E_q', E_d', flux linkages).
4. Set controller integrators to their steady-state outputs.

### Mechanical Domain
At steady state: T_mechanical = T_electrical, ω = ω_0.
Governor integrator output = P_m0.
All derivatives = 0.

### Hydraulic Domain
At steady state: Q = Q_0 (constant flow), H = H_0 (constant head at each node).
For a penstock: head losses balance reservoir head minus turbine head.
For a surge tank: surge tank level = steady-state level (dH_s/dt = 0).

### PDE (Distributed) Domain
For a pipeline at steady state, the PDE reduces to:
- dH/dx = -f/(2gDA²) * Q²  (friction head loss profile)
- dQ/dx = 0  (incompressible, no leaks)
This gives an algebraic steady-state profile, not an ODE IC.
The MOL discretization must respect this spatial profile at t=0.

## MTK Initialization Infrastructure

ModelingToolkit provides:
- `initialization_system(sys)`: extracts the algebraic initialization problem.
- `@initialization_guess`: specify initial guesses for nonlinear initialization.
- Homotopy-based continuation: (available in some MTK versions) for difficult initialization problems.

Challenges with MTK initialization in power systems context:
- Large models may have ill-conditioned Jacobians at the initialization step.
- The initialization system may be overdetermined or underdetermined if coupling conditions are not carefully written.
- MTK 9's initialization API changed significantly from v8; version compatibility wrappers needed.

## Strategies Implemented in This Package

See `src/core/initialization.jl` for implementations of:
1. `sequential_initialization`: Solves hydraulic → mechanical → electrical in sequence, using outputs of each stage as inputs to the next.
2. `powerflow_warmstart`: Runs a simplified load flow to initialize electrical variables before solving the full MTK initialization system.
3. `homotopy_initialization`: Uses parameter homotopy from a trivial (decoupled) operating point to the target operating point.
4. `guess_propagation`: Propagates initial guesses through the connection graph using known steady-state relationships.
