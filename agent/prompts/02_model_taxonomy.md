# Prompt 02 — Model Taxonomy (Milestone M2)

## Task

Develop a comprehensive taxonomy of mathematical model formulations used in power system dynamics, with a focus on classifying models by their mathematical type and physical domain.

## Deliverables

1. Complete `research/taxonomy_models.md` with classification tables.
2. Draft the taxonomy section of `paper/sections/03_taxonomy.tex`.
3. Create stub implementations for each model class in `src/causal/`.

## Classification Dimensions

- **Mathematical type**: ODE, DAE (index-1, index-2+), PDE (hyperbolic, parabolic), hybrid, stochastic, surrogate/neural.
- **Physical domain**: Electrical, mechanical, hydraulic, thermal, control.
- **Modeling paradigm**: Causal (signal-flow) vs. acausal (energy-based/port-Hamiltonian).
- **Complexity tier**: Simplified (1–2 states), standard (3–6 states), detailed (7+ states or distributed).

## Expected Output

- `research/taxonomy_models.md` with a 4-column classification table.
- One representative Julia stub per class in `src/causal/`.
- Update `paper/notes/milestone_log.md`.
