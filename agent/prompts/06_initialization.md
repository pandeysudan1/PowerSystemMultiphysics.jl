# Prompt 06 — Initialization Framework (Milestone M6)

## Task

Design and implement robust initialization strategies for coupled multiphysics systems in `src/core/initialization.jl`.

## Problem Context

Initialization of coupled ODE/DAE/PDE systems is one of the hardest practical challenges. A hydraulic-electromechanical system requires consistent initial conditions across hydraulic steady-state, power flow solution, and mechanical equilibrium simultaneously.

## Strategies to Implement

1. **Steady-state initialization**: Solve algebraic equations at t=0 to find consistent initial conditions.
2. **Power flow warm-start**: Use a simplified load-flow solution to initialize electrical variables.
3. **Sequential initialization**: Initialize subsystems in order (hydraulic → mechanical → electrical).
4. **Homotopy-based initialization**: Use MTK's built-in homotopy support where available.
5. **Guess propagation**: Propagate initial guesses through connected components.

## Deliverables

- `src/core/initialization.jl` with documented initialization functions.
- `research/initialization_challenges.md` updated with findings.
- Tests in `test/test_initialization.jl`.
- Example in `examples/09_initialization_strategies.jl`.
- Update `paper/notes/milestone_log.md`.
