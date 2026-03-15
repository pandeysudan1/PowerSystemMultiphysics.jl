# Milestone Workflow

## How to Work Through Milestones

Each milestone follows a structured cycle: **Plan → Implement → Test → Document → Log**.

### Step 1: Plan

Before writing any code, read:
- The milestone's corresponding prompt in `agent/prompts/`.
- The relevant `research/` files for background.
- The existing code in `src/` to understand interfaces.

Produce a short plan (bullet points) describing what will be created or modified.

### Step 2: Implement

- Create or modify files in `src/` following `agent/coding_style.md`.
- Each new MTK component needs: model definition, default parameters, a basic constructor, and a docstring.
- Update `src/PowerSystemMultiphysics.jl` exports if new public symbols are added.

### Step 3: Test

- Add tests in `test/` for each new function or component.
- Run `julia --project -e "using Pkg; Pkg.test()"` and confirm all tests pass.
- For numerical tests, compare against known reference values with a tolerance of `1e-6` unless otherwise specified.

### Step 4: Document

- Add or update docstrings in the source file.
- Update the relevant `docs/src/*.md` pages.
- Add examples in `examples/` if the milestone introduces user-facing functionality.

### Step 5: Log

- Append an entry to `paper/notes/milestone_log.md` with:
  - Milestone number and name.
  - Date completed.
  - Files created or modified.
  - Key decisions or deviations from the original plan.
  - Open issues for the next milestone.

## Current Milestone

**M1 — Scope and Gap Analysis** (active at package creation)

The immediate goals are:
- Finalize `research/problem_statement.md`.
- Complete `research/gap_map.md`.
- Draft `research/research_questions.md` and `research/hypotheses.md`.
- Review the tool survey outline in `research/tool_survey.md`.

## Milestone Status Table

| Milestone | Status | Branch | Notes |
|-----------|--------|--------|-------|
| M1 — Scope and Gap Analysis | In Progress | `main` | Package scaffold created |
| M2 — Model Taxonomy | Not Started | — | |
| M3 — Tool Survey | Not Started | — | |
| M4 — Causal Library | Not Started | — | |
| M5 — Acausal Library | Not Started | — | |
| M6 — Initialization | Not Started | — | |
| M7 — Benchmarks | Not Started | — | |
| M8 — Control Integration | Not Started | — | |
| M9 — Paper Writing | Not Started | — | |
| M10 — Submission | Not Started | — | |
