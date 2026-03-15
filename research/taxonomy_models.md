# Taxonomy of Power System Component Models

## Classification Framework

Power system component models are classified along four dimensions:
1. **Mathematical type** — the class of equations governing the component.
2. **Physical domain** — the energy domain in which the component primarily operates.
3. **Modeling paradigm** — causal (signal-flow) or acausal (energy-domain/port-based).
4. **Complexity tier** — simplified, standard, or detailed.

## Main Classification Table

| Model Class | Mathematical Type | Physical Domain | Paradigm | Complexity | Examples |
|-------------|------------------|-----------------|----------|------------|---------|
| Classical swing | ODE (2nd order) | Electromechanical | Causal | Simplified | Swing equation (δ, ω) |
| Voltage-behind-reactance | ODE (4–6 states) | Electrical | Causal | Standard | 4th-order generator |
| Full-order generator | ODE (6–8 states) | Electromechanical | Causal | Detailed | dq-axis model |
| Network load flow | DAE (index-1) | Electrical | Causal | Simplified | Algebraic bus equations |
| Generator + network | DAE (index-1) | Electromechanical | Causal | Standard | SMIB with network |
| Motor drive | DAE (index-2) | Electromechanical | Causal | Detailed | Induction motor |
| Penstock (lumped) | ODE | Hydraulic | Causal/Acausal | Simplified | Elastic water column |
| Penstock (water hammer) | PDE (hyperbolic) | Hydraulic | Causal | Standard | MOC or MOL |
| Gas pipeline | PDE (hyperbolic) | Fluid | Causal | Standard | Isothermal pipe model |
| Hydro turbine | ODE/Nonlinear | Hydraulic-Mech | Causal | Standard | IEEE simplified model |
| Speed governor | ODE (transfer fn) | Control | Causal | Simplified | IEEEG1, GGOV1 |
| AVR + exciter | ODE | Electrical-Control | Causal | Standard | IEEE Type-1 exciter |
| Inverter-based resource | ODE/Switched | Electrical-Control | Causal | Detailed | Grid-forming, grid-following |
| Surge tank | ODE | Hydraulic | Acausal | Simplified | Open surge tank |
| Reservoir | Algebraic | Hydraulic | Acausal | Simplified | Constant head |
| Synchronous generator | DAE | Electromechanical | Acausal | Detailed | Port-Hamiltonian form |
| Transformer | Algebraic/ODE | Electrical | Acausal | Standard | Pi-equivalent |
| Transmission line | PDE or lumped | Electrical | Acausal | Simplified-Detailed | Pi-model to wave equation |
| Switched system | Hybrid ODE | Mixed | Causal | Standard | Fault-on/fault-off |
| Neural surrogate | Data-driven | Mixed | Causal | Variable | LSTM, FNN approximation |

## Modeling Paradigm Detail

### Causal (Signal-Flow) Models
- Inputs and outputs explicitly defined.
- Equations written as explicit or semi-explicit ODEs/DAEs.
- Easy to simulate in standard ODE solvers.
- Connection requires matching input/output ports.
- Algebraic loops must be broken manually.

### Acausal (Port-Based / Energy-Domain) Models
- Connections based on through/across variable pairs (effort/flow).
- No predetermined input/output causality.
- System equations assembled automatically from connection topology.
- Algebraic loops handled by symbolic structural simplification.
- Natural for multiphysics coupling (hydraulic + mechanical + electrical).

## Port-Hamiltonian and Bond-Graph Subclasses

Port-Hamiltonian models are a special case of acausal modeling where the energy function (Hamiltonian H) and dissipation matrix R are explicitly stated. They guarantee passivity and energy conservation by construction. This is particularly valuable for:
- Stability proofs for coupled subsystems.
- Structure-preserving discretization.
- Compositional passivity verification.

Bond-graph models (Paynter, 1961) are the graphical equivalent. Both are supported conceptually by MTK's connector framework, though explicit port-Hamiltonian structure is the user's responsibility to enforce.

## Stochastic Extensions

Standard models can be extended to stochastic differential equations (SDEs) by adding noise terms:
- Process noise on mechanical input (wind, hydro head fluctuations).
- Measurement noise on sensor outputs.
- Load demand uncertainty.

MTK/SciML supports SDE simulation via `SDEProblem` with minimal changes to the component definition.
