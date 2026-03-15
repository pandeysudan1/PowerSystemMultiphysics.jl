# Prompt 05 — Acausal Model Library (Milestone M5)

## Task

Implement the acausal (port-based, energy-domain) model library in `src/acausal/` using the MTK 9 `@mtkmodel` macro and MTKSL connector conventions.

## Connectors to Implement

- `hydraulic.jl`: HydraulicPort (pressure p, flow Q).
- `rotational.jl`: RotationalPort (angular velocity ω, torque τ).
- `electrical.jl`: ElectricalPort (voltage V, current I) — single-phase and three-phase stubs.
- `thermal.jl`: ThermalPort (temperature T, heat flow Q̇).
- `signal.jl`: RealInput, RealOutput (causal signal connectors for control).

## Components to Implement

### Hydraulic
- `reservoir.jl`: Constant-head reservoir.
- `pipe.jl`: Hydraulic pipe (linear friction, inertia).
- `surge_tank.jl`: Open surge tank.

### Electromechanical
- `turbine.jl`: Hydro turbine (acausal, hydraulic + rotational ports).
- `governor.jl`: Speed governor (rotational + signal ports).
- `generator.jl`: Synchronous generator (rotational + electrical ports).
- `transformer.jl`: Transformer (electrical-electrical).
- `line.jl`: Transmission line (pi-model, electrical-electrical).
- `load.jl`: Load component (electrical port, P+Q consumption).
- `sensor_blocks.jl`: Power sensor, speed sensor.

## Assemblies

- `smib_hydro.jl`: Single machine infinite bus with hydro turbine.
- `hydro_plant.jl`: Full hydro plant (reservoir + pipe + surge tank + turbine + governor + generator).
- `ibg_test_system.jl`: Inverter-based generation test system stub.
- `multi_domain_demo.jl`: Multi-domain demonstration assembly.

## Acceptance Criteria

- All connectors pass `connect()` without error.
- All components pass `structural_simplify` when connected in a minimal circuit.
- Assembly models produce a solvable `ODEProblem`.
- Tests in `test/test_acausal.jl`.
