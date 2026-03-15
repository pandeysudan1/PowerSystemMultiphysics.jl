# Tool Survey: Power System Simulation Tools

## Scope

This survey covers simulation tools relevant to power system dynamics with a focus on: component model availability, mathematical formulation support (ODE/DAE/PDE), multiphysics coupling, control integration, and open-source reproducibility.

## Tool Comparison Table

| Tool | Type | Formulation | Causal/Acausal | Multiphysics | Control Ready | Open Source | Julia/Python API |
|------|------|-------------|----------------|--------------|---------------|-------------|-----------------|
| PSS/E | Commercial | ODE/DAE | Causal | No | Limited | No | Python (psspy) |
| PowerFactory | Commercial | ODE/DAE | Causal | Partial | Limited | No | Python API |
| PSCAD | Commercial | ODE/EMT | Causal | Partial | No | No | No |
| EMTP-RV | Commercial | ODE/EMT | Causal | No | No | No | No |
| Modelica/OpenModelica | Open-source | ODE/DAE | Acausal | Yes | Moderate | Yes | Python (OMPython) |
| Dynawo | Open-source | ODE/DAE | Acausal (Modelica) | Partial | Limited | Yes | C++ API |
| MATPOWER | Open-source | Algebraic | Causal | No | No | Yes | MATLAB/Python |
| PSAT | Open-source | ODE/DAE | Causal | No | Limited | Yes | MATLAB |
| OpenIPSL | Open-source | ODE/DAE | Acausal (Modelica) | No | No | Yes | OMPython |
| PowerSystems.jl | Julia | Data model | N/A | No | No | Yes | Native |
| PowerSimulationsDynamics.jl | Julia | ODE/DAE | Causal | No | Partial | Yes | Native |
| PowerFlows.jl | Julia | Algebraic | Causal | No | No | Yes | Native |
| ModelingToolkit.jl | Julia | ODE/DAE/SDE | Both | Yes | Yes (AnalysisPoint) | Yes | Native |
| **PowerSystemMultiphysics.jl** | **Julia** | **ODE/DAE/PDE** | **Both** | **Yes** | **Yes** | **Yes** | **Native** |

## Detailed Tool Notes

### PSS/E (Siemens PTI)
Industry-standard tool for large-scale power flow and dynamics. Component library is extensive (IEEE standard models) but closed. Python interface (psspy) allows automation but not model modification. No PDE support. No acausal modeling. Linearization available but limited to built-in models.

### PowerFactory (DIgSILENT)
Similar scope to PSS/E. DPL scripting language and Python API. Strong EMT/phasor hybrid simulation. Some multiphysics via co-simulation interfaces. Not open source. Good at protection system modeling.

### Dynawo (RTE/EDF)
Open-source, Modelica-based dynamics simulator. Components defined in Modelica, compiled to C++. Supports IEEE standard models. Good for large-scale studies. Limited PDE support. Control linearization requires external tools. Excellent reproducibility for standard cases.

### OpenIPSL
Modelica library of PSS/E-compatible models. Useful for validation against PSS/E. Uses Modelica's acausal paradigm but models are largely signal-flow in structure (Modelica can be used both ways). Not Julia-native.

### PowerSimulationsDynamics.jl
The closest existing Julia package to this project. Provides a library of causal ODE/DAE models for generators, governors, exciters, inverters. Built on SciML/MTK ecosystem. Does not support acausal modeling, PDE components, or systematic linearization workflows. Active development.

### ModelingToolkit.jl
Not a power systems tool per se, but provides the symbolic infrastructure on which this package is built. Supports ODE, DAE, SDE, PDE (via MethodOfLines.jl), and hybrid systems. Both causal and acausal component patterns supported. AnalysisPoints enable control-design workflows.

## Gap Summary from Survey

Based on this survey, the identified gaps G1–G7 (see `research/gap_map.md`) are confirmed. No existing tool provides a Julia-native, open-source framework that simultaneously addresses: unified causal/acausal modeling, PDE component integration, multiphysics coupling, and control-ready linearization with reproducible benchmarks.
