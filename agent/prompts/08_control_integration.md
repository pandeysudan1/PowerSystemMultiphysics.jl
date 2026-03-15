# Prompt 08 — Control Integration (Milestone M8)

## Task

Implement control-ready infrastructure for linearization, frequency response analysis, and controller design using AnalysisPoints and ControlSystems.jl integration.

## Deliverables

- `src/control/linearization.jl`: Wrappers around MTK `linearize()` and `linearization_function()`.
- `src/control/operating_points.jl`: Operating point computation and validation.
- `src/control/ap_wrappers.jl`: AnalysisPoint insertion helpers.
- `src/control/controller_templates.jl`: PID, lead-lag, droop controller templates.
- `ext/ControlSystemsExt.jl`: Full extension implementation (Bode, Nyquist, step response).
- Tests in `test/test_control.jl`.
- Example `examples/12_governor_frequency_response.jl`.
- Update `research/control_readiness.md` and `paper/notes/milestone_log.md`.

## Key Interfaces

```julia
# Desired usage pattern:
sys = smib_hydro_system(; H=5.0, D=0.1)
ap = add_analysis_point!(sys, :governor_output)
lsys = linearize_at_operating_point(sys, x0, p0; input=ap)
bode_plot(lsys; freq_range=(0.01, 100))
```
