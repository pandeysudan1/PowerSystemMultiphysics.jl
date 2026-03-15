# Prompt 03 — Tool Survey (Milestone M3)

## Task

Complete a structured survey of existing power system simulation tools, covering both commercial and open-source options, and produce comparison tables suitable for the paper.

## Tools to Survey

- **Commercial**: PSS/E, PowerFactory, PSCAD, EMTP-RV.
- **Open-source (non-Julia)**: OpenIPSL (Modelica), Dynawo (C++/Modelica), MATPOWER, PSAT.
- **Julia ecosystem**: PowerSystems.jl, PowerSimulationsDynamics.jl, PowerFlows.jl.
- **General-purpose**: Modelica/OpenModelica, Simulink/Simscape.

## Comparison Criteria

- Causal vs. acausal modeling support.
- Mathematical formulations supported (ODE/DAE/PDE).
- Initialization approach.
- Control integration (linearization, frequency response).
- Multiphysics coupling support.
- Open-source / reproducibility.
- Julia/Python/Modelica interoperability.

## Deliverables

1. Complete `research/tool_survey.md` with comparison table.
2. Draft `paper/sections/04_literature_survey.tex`.
3. Update `research/hydropower_survey.md` and `research/multiphysics_survey.md`.
4. Update `paper/notes/milestone_log.md`.
