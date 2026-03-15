# Hydropower Modeling Survey

## Overview

Hydropower plants present a rich multiphysics modeling challenge because they couple: hydraulic flow dynamics (penstock, surge tank, reservoir), turbine energy conversion (hydraulic-to-mechanical), speed governor control (mechanical feedback), and generator electromechanics (mechanical-to-electrical). This document surveys the modeling approaches used across domains.

## Hydraulic System Modeling

### Lumped Elastic Water Column Model
The most common simplified model. The penstock is represented by a single inertia constant (water starting time T_w) and an elastic wave effect (wave travel time T_e):
- T_w = LQ₀ / (gH₀A) [water starting time, s]
- T_e = L / a [wave travel time, s]

IEEE Working Group (1992) provides standard transfer functions. Used in IEEEG1 and other standard governors.

### Nonlinear Penstock Model
Accounts for friction losses and the nonlinear head-flow-speed relationship of the turbine. Requires numerical integration. The momentum equation for an incompressible conduit:
- dQ/dt = (gA/L) * (H_res - H_t - f*Q|Q|)

### Water Hammer (Distributed PDE Model)
Full distributed model using the Saint-Venant or elastic water hammer equations:
- ∂H/∂t + (a²/gA) ∂Q/∂x = 0
- ∂Q/∂t + gA ∂H/∂x + f/(2DA) * Q|Q| = 0

These hyperbolic PDEs are typically solved by the method of characteristics (MOC) or method of lines (MOL). MOC is the standard in hydraulics (Wylie & Streeter); MOL is more amenable to MTK integration.

### Surge Tank Models
Open surge tanks provide pressure relief and are modeled by:
- A_s * dH_s/dt = Q_p - Q_t (mass balance)
- H = H_s + resistance losses

## Turbine Modeling

### IEEE Simplified Nonlinear Turbine Model (IEEEG1 compatible)
Transfer function relating net head h and gate opening G to mechanical power output P_m. Standard reference: IEEE Committee Report (1973, 1992).

### Detailed Francis Turbine Model
Tabulated hill charts (flow coefficient vs. head coefficient vs. efficiency). Used for accurate part-load and off-design simulation. Requires interpolation of manufacturer data.

### Kaplan (Adjustable Blade) Turbine
Two control variables: guide vane opening and runner blade angle. Double-regulating operation. More complex governor design.

## Governor Modeling

Standard IEEE governor models for hydropower:
- **GGOV1**: General governor model.
- **IEEEG1**: IEEE Type 1 speed governor (widely used, includes servo, gate limiter, penstock).
- **IEEEG2**: For steam turbines (different T_w treatment).
- **PIDGOV**: PID-based governor.
- **WEHGOV**: Woodward EG governor.

## Survey of Hydropower Simulation Tools

| Tool | Hydraulic Model | Turbine Model | Governor | Grid Coupling | Open Source |
|------|----------------|---------------|----------|---------------|-------------|
| PSS/E | Lumped (T_w) | Simplified | IEEEG1, GGOV1 | Full grid | No |
| PowerFactory | Lumped + detailed | Simplified + detailed | Standard + custom | Full grid | No |
| SIMSEN (EPFL) | MOC, lumped | Detailed (hill charts) | Custom | Partial | No |
| HEC-RAS | MOC | None | None | No | Yes |
| MATLAB/Simulink | Lumped + custom | Simplified | Custom | Manual | No |
| Dynawo | Lumped | Simplified | IEEEG1 | Full grid | Yes |
| PowerSimulationsDynamics.jl | Lumped (T_w) | Simplified | IEEEG1 | Full grid | Yes |
| **PowerSystemMultiphysics.jl** | **Lumped + MOL PDE** | **Simplified + detailed** | **IEEEG1 + custom** | **Full grid** | **Yes** |

## Key References

- IEEE Working Group on Prime Mover and Energy Supply Models (1992): "Hydraulic turbine and turbine control models for system dynamic studies."
- Kundur, P. (1994): "Power System Stability and Control," Chapter 15.
- Wylie, E.B. & Streeter, V.L. (1993): "Fluid Transients in Systems."
- Anderson, P.M. & Fouad, A.A. (1977): "Power System Control and Stability."
- Nicolet, C. (2007): "Hydroacoustic modelling and numerical simulation of unsteady operation of hydroelectric systems." EPFL Thesis.
