# Literature Overview

## Key References

### Power System Dynamics
- Anderson, P.M. & Fouad, A.A. (1977). *Power System Control and Stability*. Iowa State University Press.
- Kundur, P. (1994). *Power System Stability and Control*. McGraw-Hill.
- Machowski, J., Bialek, J.W. & Bumby, J.R. (2008). *Power System Dynamics: Stability and Control* (2nd ed.). Wiley.

### Hydropower Modeling
- IEEE Working Group on Prime Mover and Energy Supply Models (1992). "Hydraulic turbine and turbine control models for system dynamic studies." *IEEE Transactions on Power Systems*, 7(1), 167–179.
- Kundur, P. (1994). Chapter 15: Prime Mover and Energy Supply Systems.
- Wylie, E.B. & Streeter, V.L. (1993). *Fluid Transients in Systems*. Prentice Hall.
- Chaudhry, M.H. (2014). *Applied Hydraulic Transients* (3rd ed.). Springer.
- IEEE Std 1207-2011. *IEEE Guide for the Application of Turbine Governing Systems for Hydroelectric Generating Units*.

### Julia/SciML Ecosystem
- Rackauckas, C. & Nie, Q. (2017). "DifferentialEquations.jl – A Performant and Feature-Rich Ecosystem for Solving Differential Equations in Julia." *Journal of Open Research Software*, 5(1).
- Ma, Y. et al. (2021). "ModelingToolkit: A Composable Graph Transformation System For Equation-Based Modeling." arXiv:2103.05244.

### Open-Source Power System Tools
- Milano, F. (2010). *Power System Modelling and Scripting*. Springer. (PSAT)
- Bezanson, J. et al. (2017). "Julia: A Fresh Approach to Numerical Computing." *SIAM Review*, 59(1), 65–98.

### Multiphysics Simulation
- Modelica Association (2021). *Modelica® – A Unified Object-Oriented Language for Systems Modeling, Language Specification Version 3.5*.
- Cellier, F.E. & Kofman, E. (2006). *Continuous System Simulation*. Springer.

## Related Julia Packages

| Package | Purpose | Relevance |
|---------|---------|-----------|
| PowerSystems.jl | Data structures for power systems | Data model for grid topology |
| PowerSimulationsDynamics.jl | Causal ODE dynamics simulation | Closest existing Julia alternative |
| ModelingToolkit.jl | Symbolic ODE/DAE/PDE modeling | Core framework |
| ModelingToolkitStandardLibrary.jl | Standard MTKSL components | Electrical/mechanical connectors |
| MethodOfLines.jl | Symbolic PDE discretization | PDE components (optional ext) |
| ControlSystems.jl | Control design and analysis | Bode/Nyquist/LQR (optional ext) |
| DifferentialEquations.jl | Numerical ODE/DAE solvers | Simulation backend |
