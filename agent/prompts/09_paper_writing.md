# Prompt 09 — Paper Writing (Milestone M9)

## Task

Write the full journal paper in `paper/sections/`. Each section should be complete, cite relevant references from `paper/references.bib`, and include all planned figures and tables.

## Section Assignments

| File | Section | Word Target |
|------|---------|-------------|
| `00_abstract.tex` | Abstract | 250 |
| `01_introduction.tex` | Introduction | 800 |
| `02_problem_statement.tex` | Problem Statement | 600 |
| `03_taxonomy.tex` | Model Taxonomy | 1000 |
| `04_literature_survey.tex` | Literature Survey | 1500 |
| `05_framework_design.tex` | Framework Design | 1200 |
| `06_causal_models.tex` | Causal Models | 1500 |
| `07_acausal_models.tex` | Acausal Models | 1500 |
| `08_initialization.tex` | Initialization | 800 |
| `09_benchmarks.tex` | Benchmarks & Validation | 1200 |
| `10_case_study.tex` | Case Study | 1000 |
| `11_control.tex` | Control Integration | 800 |
| `12_discussion.tex` | Discussion | 600 |
| `13_conclusion.tex` | Conclusion | 400 |

## Writing Guidelines

- Follow IEEE Transactions formatting conventions.
- Cite using BibLaTeX `\autocite{}` commands.
- Figures: reference by `\ref{fig:...}`, define in `results/figures/`.
- Tables: use `booktabs` style.
- All Julia code in listings uses `lstlisting` with `language=Julia`.

## Deliverables

- All 14 section files complete.
- `paper/references.bib` with all citations.
- `paper/main.tex` compiles without errors.
- `paper/notes/writing_queue.md` cleared.
- Update `paper/notes/milestone_log.md`.
