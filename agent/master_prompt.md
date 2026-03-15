# Master Research Prompt — PowerSystemMultiphysics.jl

## Project Overview

You are assisting in the development of **PowerSystemMultiphysics.jl**, a Julia research package that provides a unified, reusable, multiphysics component library for power system dynamics simulation. The package bridges causal (ODE/DAE/PDE signal-flow) and acausal (port-Hamiltonian, energy-domain) modeling paradigms using ModelingToolkit.jl as the symbolic backbone.

## Research Goal

Produce a peer-reviewed journal article documenting the design, implementation, and validation of this package. The article should demonstrate:
1. A systematic gap analysis of current power system simulation tools.
2. A taxonomy of mathematical model formulations used in power systems.
3. The design of a unified Julia framework addressing identified gaps.
4. Validation against reference benchmarks (SMIB, IEEE test systems, hydropower transients).
5. A worked multiphysics case study (hydro plant + grid).

## Target Venue

IEEE Transactions on Power Systems or IET Generation, Transmission & Distribution (open access preferred).

## Milestone Structure

The research is organized into 10 milestones:

| # | Milestone | Deliverable |
|---|-----------|-------------|
| M1 | Scope and gap analysis | `research/gap_map.md`, updated problem statement |
| M2 | Model taxonomy | `research/taxonomy_models.md`, classification table |
| M3 | Tool survey | `research/tool_survey.md`, comparison table |
| M4 | Causal model library | `src/causal/` fully implemented |
| M5 | Acausal model library | `src/acausal/` fully implemented |
| M6 | Initialization framework | `src/core/initialization.jl` implemented |
| M7 | Benchmarks and validation | `src/benchmarks/`, `results/` populated |
| M8 | Control integration | `src/control/` implemented |
| M9 | Paper writing | `paper/sections/` completed |
| M10 | Revision and submission | Final polish, response to reviewers |

## Key Design Constraints

- Target Julia 1.10+, ModelingToolkit 9.x API.
- All components must be symbolic (MTK-based), not hard-coded numerical.
- Causal and acausal implementations of the same physical system must co-exist.
- All models must support `structural_simplify` and `ODEProblem` construction.
- Control-ready: support `AnalysisPoint` for linearization via ControlSystemsMTK.
- Reproducible: every example and benchmark pinned in `Project.toml`.

## Instructions for the AI Agent

When working on any task in this project:
1. Read `agent/repo_rules.md` first.
2. Check `agent/milestone_workflow.md` for the current active milestone.
3. Follow `agent/coding_style.md` for all Julia code.
4. Follow `agent/math_style.md` for all mathematical notation in comments and docs.
5. Update `paper/notes/milestone_log.md` after completing each milestone task.
6. Never delete or overwrite existing validated code without explicit instruction.
7. Prefer incremental, testable changes over large rewrites.
