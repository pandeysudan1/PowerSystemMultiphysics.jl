# Control Integration Requirements

## Definition of Control Readiness

A simulation model is "control ready" if it can be used directly — without manual reformulation — for:
1. **Linearization**: Computing the Jacobian matrices A, B, C, D of the state-space representation at an operating point.
2. **Transfer function extraction**: Computing G(s) = C(sI - A)^{-1} B + D for specified input-output pairs.
3. **Loop analysis**: Inserting gain/phase margin analysis points at controller output or plant input.
4. **Controller synthesis**: Using the linearized model as input to controller design algorithms (e.g., LQR, H-infinity, pole placement).
5. **Frequency response**: Computing Bode/Nyquist plots from the nonlinear model via frequency sweep or linearization.

## Current Gap in Power System Tools

Most power system simulation tools (PSS/E, Dynawo, PowerSimulationsDynamics.jl) are designed for time-domain simulation. Linearization is either:
- Not available (Dynawo, OpenIPSL).
- Available only for built-in models (PSS/E LSYSAN, PowerFactory modal analysis).
- Available via external numerical perturbation (PowerSimulationsDynamics.jl SmallSignalOutput).

The key limitation is that models are not designed with explicit input-output ports for control purposes. When a modeler wants to analyze the governor frequency loop, they must manually identify the loop-breaking point and reformulate the equations.

## AnalysisPoint Approach (MTK)

ModelingToolkit's `AnalysisPoint` connector provides a systematic solution:

```julia
# Insert an analysis point at the governor output
@named ap = AnalysisPoint()
# Connect in the signal path
connect(governor.output, ap, turbine.gate_input)
# Linearize at this point
matrices, _ = linearize(sys, [ap.u], [generator.omega])
```

This approach:
- Requires no reformulation of the plant model.
- Works on any MTK ODESystem, not just power systems models.
- Returns exact symbolic Jacobians (no numerical perturbation required for linear models).
- Integrates with ControlSystems.jl for controller design.

## Requirements for This Package

All components in `src/` must satisfy:
1. **Signal ports**: Every component with control inputs must expose an `RealInput` port.
2. **Measurement ports**: Every component with measurable outputs must expose a `RealOutput` port.
3. **AnalysisPoint-compatible**: Signal paths must be composed of connectable ports (not hardcoded internal signal flow).
4. **Operating point documentation**: Each component's docstring specifies the nominal operating point and the expected steady-state values of all ports.

## Planned Control Workflows

- Governor frequency loop Bode plot (B5 benchmark).
- AVR voltage loop Nyquist plot.
- SMIB small-signal eigenvalue analysis.
- Hydro plant closed-loop step response.
- Multi-loop PID design for hydro governor.
