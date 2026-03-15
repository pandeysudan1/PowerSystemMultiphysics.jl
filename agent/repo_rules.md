# Repository Rules

## General Principles

1. **No breaking changes without a milestone bump.** Any change that alters a public API must be tagged in `paper/notes/milestone_log.md` and version-bumped in `Project.toml`.
2. **Every new file must have a header comment** describing its purpose and the milestone that introduced it.
3. **Tests must accompany implementation.** Every new function in `src/` must have at least one `@test` in `test/`.
4. **No `Pkg.add` calls inside source files.** All dependencies declared in `Project.toml`.
5. **Use `@info`, `@warn`, `@error` macros** instead of raw `println` for logging inside library code.

## File Organization

- All symbolic (MTK) model definitions go in `src/causal/` or `src/acausal/`.
- Utility functions (non-MTK) go in `src/core/`.
- Benchmark definitions go in `src/benchmarks/`.
- Control-specific wrappers go in `src/control/`.
- No implementation code in `examples/` — examples only use the public API.
- No implementation code in `scripts/` — scripts are orchestration only.

## Naming Conventions

- Module names: `PascalCase`.
- Functions: `snake_case`.
- MTK components (created with `@mtkmodel` or `@named`): `PascalCase`.
- Parameters: `snake_case` with units in docstring.
- Constants: `UPPER_SNAKE_CASE`.
- Test sets: descriptive strings matching the function or component being tested.

## Git Workflow

- Branch naming: `milestone/M<N>-short-description`.
- Commit messages: `[MN] Short imperative description`.
- Do not commit `Manifest.toml` (it is gitignored).
- Tag releases as `v0.1.0`, `v0.2.0`, etc. aligned with milestones.

## Documentation

- All exported symbols must have a docstring with at minimum: purpose, arguments, returns, and one example.
- Mathematical notation in docstrings follows `agent/math_style.md`.
- Docstrings use triple-quoted strings and Markdown formatting.

## Version Sensitivity

- Wrap any MTK API calls that changed between versions in `src/core/versioning.jl`.
- Check `isdefined` or `pkgversion` guards before calling version-specific functions.
- Document the MTK version requirement for each component in its header comment.
