# Milestone Log

This file tracks completed milestone tasks, key decisions, and open issues for the PowerSystemMultiphysics.jl project and associated paper.

---

## M1 — Scope and Gap Analysis

**Date**: 2026-03-10
**Status**: Package scaffold created. Research documents drafted.

### Files Created
- `Project.toml` — package manifest with dependencies and compat bounds.
- `README.md` — package purpose statement.
- All directories in the package tree.
- `research/problem_statement.md` — detailed problem statement.
- `research/gap_map.md` — gap table G1–G7.
- `research/research_questions.md` — RQ1–RQ7.
- `research/hypotheses.md` — H1–H5 testable hypotheses.
- `research/novelty_claims.md` — N1–N5 novelty claims.
- `research/taxonomy_models.md` — preliminary taxonomy.
- `research/causal_vs_acausal.md` — paradigm comparison.
- `research/tool_survey.md` — tool comparison table.
- `research/hydropower_survey.md` — hydropower modeling survey.
- `research/multiphysics_survey.md` — multiphysics approaches.
- `research/initialization_challenges.md` — initialization problem overview.
- `research/control_readiness.md` — control integration requirements.
- `research/benchmark_matrix.md` — proposed benchmark cases B1–B8.
- Full `src/` tree (all files as stubs or partial implementations).
- Full `test/` tree (test stubs with placeholder @test blocks).
- Full `examples/` tree (01–13, all with meaningful headers).
- Full `paper/` tree (main.tex, references.bib, 14 section files).
- All scripts in `scripts/`.
- All docs in `docs/`.
- All agent docs in `agent/`.

### Key Decisions
1. Used MTK 9 as the minimum version (breaking from MTK 8).
2. Used weak dependencies for ControlSystems, MethodOfLines, Plots to avoid heavy load on package import.
3. Research questions and hypotheses explicitly tied to benchmark cases for testability.
4. Seven gaps identified (G1–G7), including G6 (version stability) which is unusual in the literature.

### Open Issues for M2
- Refine the taxonomy table with literature-backed model classifications.
- Identify specific reference papers for each model class.
- Decide on the exact MTK `@mtkmodel` connector API (check MTKSL v2 conventions).

---

## M2 — Model Taxonomy (Not Started)

---

## M3 — Tool Survey (Not Started)

---

## M4 — Causal Library (Not Started)

---

## M5 — Acausal Library (Not Started)

---

## M6 — Initialization (Not Started)

---

## M7 — Benchmarks (Not Started)

---

## M8 — Control Integration (Not Started)

---

## M9 — Paper Writing (Not Started)

---

## M10 — Submission (Not Started)
