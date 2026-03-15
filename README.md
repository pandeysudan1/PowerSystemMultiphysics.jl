# PowerSystemMultiphysics.jl

`PowerSystemMultiphysics.jl` is a Julia research package for symbolic, multiphysics power-system dynamics modeling with `ModelingToolkit.jl`. It combines causal models (`ODE`/`DAE`/`PDE`/hybrid) and acausal connector-based models in one codebase so you can study the same physical problem from multiple modeling viewpoints.

## Introduction

`PowerSystemMultiphysics.jl` is a unified Julia framework for modeling power-system dynamics across hydraulic, mechanical, electrical, thermal, and control domains. It is built on `ModelingToolkit.jl` and supports both causal formulations (`ODE`/`DAE`/`PDE`/hybrid) and acausal connector-based assemblies in the same package.

The package is designed for research workflows where you want to compare modeling paradigms on the same benchmark problem, study multiphysics coupling effects, and keep symbolic model composition reproducible.

Current development status:

- Strongest maturity today: causal ODE model library and its verification tests.
- Broad API coverage: DAE/PDE, hybrid models, acausal components/assemblies, benchmark registry, and control-analysis interfaces.
- Ongoing work: full validation coverage for acausal and some higher-level example paths, plus optional plotting/control/PDE extension methods.

In short, this repository is an actively developed research package with a robust core and expanding end-to-end validation.

## Features And Capabilities

### Finished And Working Well

- Unified causal and acausal modeling architecture in one package.
- Symbolic model composition using `ModelingToolkit.jl` across all major modules.
- Strong causal ODE library with first-order, second-order, swing, governor, turbine, and load components.
- Multidomain component definitions (hydraulic, rotational, electrical, thermal, signal) with reusable connector patterns.
- Benchmark registry framework with case metadata, builders, and analytical/reference helper utilities.
- Initialization and operating-point support utilities for nonlinear model setup.

### In Progress / Remaining To Move The Package Forward

- Complete validation coverage for acausal components and assemblies with non-stub tests.
- Finalize DAE and PDE end-to-end example workflows so all advertised paths are runnable.
- Expand benchmark reproducibility with populated reference datasets and comparison outputs.
- Finish control-analysis and plotting extension methods (`PlotsExt`, `ControlSystemsExt`, `MethodOfLinesExt`).
- Align docs and examples to current maturity so every documented feature has a maintained runnable example.

## Repository Scope

The package scope is intentionally broad and layered:

### Scope Already Implemented

- Causal ODE models: first-order blocks, second-order blocks, swing equations, governors, turbines, and loads.
- Causal DAE/PDE/hybrid APIs: model definitions for SMIB DAE, pipeline and water-hammer MOL paths, and event-driven hybrids.
- Acausal connector and component library: hydraulic, rotational, electrical, thermal, and signal-domain building blocks.
- Acausal assemblies: `smib_hydro_system`, `hydro_plant_system`, `multi_domain_demo_system`, and inverter-based grid models.
- Benchmark and control scaffolding: benchmark case registry plus control/linearization interface points.

### Scope Remaining For Near-Term Roadmap

- Convert all partial/stub pathways into fully verified simulation workflows.
- Raise test depth in DAE/PDE/acausal/control areas to match causal ODE quality.
- Provide complete benchmark datasets and CI-backed reproducibility checks.
- Harden extension-level tooling so plotting and control-analysis are first-class user workflows.

## Getting Started

For local development, use the package from the repo root:

```julia
using Pkg
Pkg.activate(".")
Pkg.instantiate()

using PowerSystemMultiphysics
```

## Tutorial: One Case, Six Modeling Views (100 MW, +10% Load Step)

This tutorial verifies the package claim that the same physical problem can be studied through multiple modeling viewpoints in one codebase.

Common case definition used in all views:

- Base plant export: `100 MW` (`1.0 pu`)
- Disturbance: `+10%` load step (`1.1 pu`) at `t = 10 s`
- Horizon: `0-70 s`
- Focus variable: frequency or power/flow proxy response

Generate all six solved tutorial plots with:

```bash
julia --project=. scripts/generate_multiview_tutorial_plots.jl
```

### 1. Causal ODE View

![Tutorial ODE view](results/figures/tutorial_case_ode.png)

Uses a reduced governor-turbine-generator ODE state model and applies the load step directly in the reference signal.

### 2. Causal DAE View

![Tutorial DAE view](results/figures/tutorial_case_dae.png)

Uses a DAE-style formulation with algebraic electrical power and dynamic mechanical state, under the same 10% step.

### 3. Causal PDE View

![Tutorial PDE view](results/figures/tutorial_case_pde.png)

Uses a method-of-lines hydraulic pipeline view where the same step is represented as a demand increase; the plotted response is a flow-to-power proxy.

### 4. Causal Hybrid View

![Tutorial hybrid view](results/figures/tutorial_case_hybrid.png)

Uses a continuous swing model with a discrete timed event at `t = 10 s` to apply the 10% step, demonstrating hybrid event handling.

### 5. Acausal Connector-Based View

![Tutorial acausal view](results/figures/tutorial_case_acausal.png)

Uses `smib_hydro_system` (connector-based assembly) in a two-phase run (`Pref = 1.0` then `Pref = 1.1`) to realize the same case study in acausal form.

### 6. Cross-View Comparison

![Tutorial comparison view](results/figures/tutorial_case_comparison.png)

Overlays ODE, DAE, PDE proxy, hybrid, and acausal responses to compare transient shape, damping, and settling trends under one unified scenario.

## Three README Examples

### 1. Causal SMIB Swing Dynamics

This is the simplest electromechanical transient entry point: a classical single-machine infinite-bus model with electrical power computed from the SMIB power-angle relation.

```julia
using PowerSystemMultiphysics
using ModelingToolkit
using OrdinaryDiffEq

@named sys = SwingEquationSMIB(
    H = 5.0,
    D_damp = 0.1,
    P_m = 0.8,
    E_prime = 1.05,
    V_inf = 1.0,
    X_d_prime = 0.3,
)

ssys = structural_simplify(sys)
delta0 = smib_equilibrium_angle(0.8, 1.05, 1.0, 0.3)
u0 = [
    ssys.delta => delta0 + 0.1,
    ssys.omega => 0.0,
]

prob = ODEProblem(ssys, u0, (0.0, 10.0))
sol = solve(prob, Rodas5P())
```

What this example shows:

- First-swing rotor-angle dynamics.
- A compact causal formulation for textbook SMIB studies.
- A good starting point for benchmark case `B1`.

### 2. Acausal Hydro-SMIB Assembly

This example uses the connector-based assembly to couple reservoir, penstock, turbine, governor, generator, and infinite bus in one model.

```julia
using PowerSystemMultiphysics
using ModelingToolkit
using OrdinaryDiffEq

sys  = smib_hydro_system()
ssys = structural_simplify(sys)

g = 9.81
A = 3.14
L = 500.0
f = 0.02
D_h = 2.0

K_f      = f * L / (2 * g * D_h * A^2)
gAL      = g * A / L
h_ss     = gAL * 290.0 / (K_f * 900.0 + gAL * 290.0)
Q_ss     = 30.0 * sqrt(h_ss)
P_m_ss   = 1.1 * sqrt(h_ss) * h_ss
delta_ss = asin(P_m_ss * 0.3 / (1.05 * 1.0))

u0 = [
    ssys.generator.delta => delta_ss,
    ssys.generator.omega => 0.0,
    ssys.penstock.Q      => Q_ss,
    ssys.governor.x1     => 0.0,
    ssys.governor.x2     => 1.0,
    ssys.turbine.h       => h_ss,
]

prob = ODEProblem(ssys, u0, (0.0, 30.0))
sol = solve(prob, Rodas5P())
```

What this example shows:

- A reusable acausal component library rather than one hard-coded monolithic model.
- Explicit hydraulic-mechanical-electrical coupling.
- The research direction behind benchmark case `B6`.

### 3. Active Power-Frequency Control For A Trollheim-Like SMIB

The repo already contains the building blocks for governor, turbine, and generator dynamics, but the top-level closed-loop example file `examples/05_governor_turbine_closed_loop.jl` is still a placeholder. To make the intended capability concrete, the plotting workflow is defined in `scripts/generate_readme_plots.jl` as a tuned reduced closed-loop SMIB model using the same governor-turbine-generator structure summarized below.

- `src/acausal/components/governor.jl`
- `src/acausal/components/turbine.jl`
- `src/acausal/components/generator.jl`

Why this version is better posed:

- In a strict SMIB model, the external grid is an infinite bus, so a permanent local frequency offset is not the right steady-state variable for dispatch tracking.
- A permanent active-power export increase should therefore be represented as a grid dispatch / power-reference change, not as an uncompensated permanent load disturbance at the machine terminal.
- The revised plots use that formulation and are tuned directly against the reduced dispatch-tracking equations shown here, which makes the README figures stable and interpretable.

Scenario:

- Plant interpretation: a Trollheim-like hydropower unit on a `150 MVA` base
- Grid interpretation: connected to the Statnett transmission grid, represented as a `400 kV`, `50 Hz` infinite bus at the Trollheim/Surna node
- Initial export: `75 MW = 0.50 pu`
- New dispatch target: `90 MW = 0.60 pu` at `t = 10 s`
- Governor tuning: `R = 0.10`, `T_pilot = 0.04 s`, `T_servo = 0.25 s`
- Hydro lag: `T_water = 3.5 s`
- Generator dynamics: `H = 5 s`, `D = 1.8`
- Electrical stiffness: `K_e = 1.10 pu`

Model equations:

```text
T_pilot * x_govdot = -(1/R) * omega - x_gov
T_servo * gatedot  = x_gov + gate_ref(P_ref) - gate
T_water * qdot     = -q + gate
Pm                 = A_t * q - D_turb * omega
Pe                 = (E' * V_inf / Xeq) * sin(delta)
2H * omegadot      = Pm - Pe - D * omega
deltadot           = omega_s * omega
```

Regenerate these plots with `scripts/generate_readme_plots.jl`.

#### Frequency Response

![SMIB frequency response](results/figures/readme_smib_afc_frequency.png)

Interpretation: the dispatch change produces a small transient frequency dip, then the governor-turbine loop raises gate opening and water flow until the generator settles at the new export level while staying synchronized to the external grid.

#### Active Power Balance

![SMIB power balance](results/figures/readme_smib_afc_power.png)

Interpretation: the mechanical power and electrical export both move from `0.50 pu` to `0.60 pu`, which is the correct steady-state behavior for a dispatch increase in an SMIB representation of a hydropower unit connected to a strong transmission grid.

#### Governor Gate

![SMIB governor gate](results/figures/readme_smib_afc_governor_gate.png)

Problem: after the dispatch target jumps from `0.50 pu` to `0.60 pu`, the plant needs a fast control action that changes the turbine inlet command without introducing a large frequency excursion.

Solution behavior: the governor gate moves almost immediately after the `t = 10 s` step and rises toward the new operating point. This is the first control layer in the response, translating the dispatch request into a hydraulic command before the slower water-column dynamics catch up.

#### Penstock Flow

![SMIB penstock flow](results/figures/readme_smib_afc_penstock_flow.png)

Problem: hydraulic inertia prevents the penstock and turbine flow from tracking the gate command instantly, so the transient water response must remain smooth and well damped.

Solution behavior: the penstock flow follows the gate with a visible lag set by `T_water = 3.5 s`. The curve shows a controlled hydraulic ramp rather than an abrupt jump, which is the expected reduced-order representation of water-column dynamics in a Trollheim-like unit.

#### Governor Pilot State

![SMIB governor pilot state](results/figures/readme_smib_afc_governor_pilot.png)

Problem: the governor needs an internal fast state that reacts to speed error and reference change, otherwise the gate channel would respond too slowly or with poor damping.

Solution behavior: the governor pilot state reacts sharply around the dispatch event and then decays as the loop approaches the new equilibrium. That makes it a useful diagnostic view of the controller's short-time effort and shows that the fast governor action remains bounded.

#### Rotor Angle

![SMIB rotor angle](results/figures/readme_smib_afc_rotor_angle.png)

Interpretation: the rotor angle shifts smoothly to a new power-angle equilibrium associated with the higher export target while the machine remains synchronized to the infinite bus.

## Current Positioning

The strongest public framing for this repository is:

> A Julia research package for symbolic multiphysics power-system dynamics, already containing substantial model implementations, but still under active validation and example hardening.

That framing is defensible from the current contents of the repo. A stronger claim such as "production-ready package" or "fully benchmark-validated library" is not yet supported by the examples and tests that are present today.
