# ============================================================
# file: src/acausal/assemblies/multi_domain_demo.jl
# purpose: Minimal demonstration assembly connecting all four physical
#          domains (hydraulic, mechanical, electrical, thermal) to show
#          the multiphysics coupling capability of the package.
#          Used in examples/08_multiphysics_coupling.jl.
# milestone: M5
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  Inline thermal component — cable heating model                    #
#                                                                     #
#  There is no dedicated thermal component file yet (only the        #
#  ThermalPort connector).  Two simple components are defined here   #
#  to demonstrate the thermal domain.                                #
# ------------------------------------------------------------------ #

"""
    CableThermalModel

Lumped-parameter cable heating model with one ODE state (temperature).

The cable absorbs electrical losses `P_loss` (a parameter that can be set
proportional to the generator's output power) and dissipates heat to ambient
through a thermal resistance `R_th`.

```
C_th · dT_cable/dt = P_loss · S_base − (T_cable − T_amb) / R_th
```

**State**: `T_cable(t)` [°C]
**Parameters**
- `C_th`   : Thermal capacitance [J/K]  (default 500.0)
- `R_th`   : Thermal resistance [K/W]  (default 0.02)
- `T_amb`  : Ambient temperature [°C]  (default 20.0)
- `P_loss` : Normalised electrical losses [pu]  (default 0.02)
- `S_base` : System MVA base [VA]  (default 100 MW)

**Note** In a fully coupled multiphysics system, `P_loss` would be driven by
a signal connected to the generator's electrical output.  For this demo it is
kept as a parameter to avoid requiring a cross-domain transducer component.
"""
@mtkmodel CableThermalModel begin
    @parameters begin
        C_th   = 500.0,  [description = "Thermal capacitance [J/K]"]
        R_th   = 0.02,   [description = "Thermal resistance [K/W]"]
        T_amb  = 20.0,   [description = "Ambient temperature [°C]"]
        P_loss = 0.02,   [description = "Normalised cable losses [pu]"]
        S_base = 100e6,  [description = "System MVA base [VA]"]
    end
    @variables begin
        T_cable(t) = 20.0, [description = "Cable temperature [°C]"]
    end
    @equations begin
        C_th * D(T_cable) ~ P_loss * S_base - (T_cable - T_amb) / R_th
    end
end


# ------------------------------------------------------------------ #
#  multi_domain_demo_system                                           #
# ------------------------------------------------------------------ #

"""
    multi_domain_demo_system(; kwargs...) -> ODESystem

Build a minimal multiphysics demonstration system coupling all four domains:

| Domain      | Component(s)                                |
|-------------|---------------------------------------------|
| Hydraulic   | `Reservoir → HydraulicPipe → HydroTurbine` |
| Mechanical  | `HydroTurbine.shaft → ClassicalGenerator`   |
| Electrical  | `ClassicalGenerator.terminal → InfiniteBus` |
| Thermal     | `CableThermalModel` (parametric coupling)   |

The thermal component represents cable heating from transmission losses.
`P_loss` should be set to match the expected generator output fraction.

**Keyword arguments**
- `H_res`    : Reservoir head [m]  (default 300.0)
- `H_tail`   : Tailwater head [m]  (default 10.0)
- `L_pen`    : Penstock length [m]  (default 500.0)
- `A_pen`    : Penstock area [m²]  (default 3.14)
- `f_pen`    : Darcy friction factor [-]  (default 0.02)
- `D_pen`    : Hydraulic diameter [m]  (default 2.0)
- `H0`       : Turbine nominal net head [m]  (default 290.0)
- `Q0`       : Turbine nominal flow [m³/s]  (default 30.0)
- `P_base`   : Machine MVA base [W]  (default 100 MW)
- `omega_0`  : Synchronous speed [rad/s]  (default 2π×50)
- `H_gen`    : Generator inertia [s]  (default 5.0)
- `D_damp`   : Generator damping [pu]  (default 0.1)
- `E_prime`  : Generator internal voltage [pu]  (default 1.05)
- `X_d`      : d-axis transient reactance [pu]  (default 0.3)
- `P_cable`  : Cable loss fraction [pu] fed to thermal model (default 0.02)
- `R_gov`    : Governor droop [pu/pu]  (default 0.05)
- `T1_gov`   : Governor pilot valve time constant [s]  (default 0.1)
- `T3_gov`   : Governor servo time constant [s]  (default 0.3)
- `name`     : ODESystem name  (default `:multi_domain_demo`)

**Returns** An unstructurally-simplified `ODESystem`.

# Example
```julia
sys  = multi_domain_demo_system()
ssys = structural_simplify(sys)
```
"""
function multi_domain_demo_system(;
    H_res    = 300.0,
    H_tail   = 10.0,
    L_pen    = 500.0,
    A_pen    = 3.14,
    f_pen    = 0.02,
    D_pen    = 2.0,
    H0       = 290.0,
    Q0       = 30.0,
    P_base   = 100e6,
    omega_0  = 314.159265358979,
    H_gen    = 5.0,
    D_damp   = 0.1,
    E_prime  = 1.05,
    X_d      = 0.3,
    P_cable  = 0.02,
    R_gov    = 0.05,
    T1_gov   = 0.1,
    T3_gov   = 0.3,
    name     = :multi_domain_demo,
)
    # ── Hydraulic domain ──────────────────────────────────────────────
    @named reservoir = Reservoir(H_res = H_res)
    @named penstock  = HydraulicPipe(
        L = L_pen, A = A_pen, f = f_pen, D_hyd = D_pen,
    )
    @named tailwater = Tailwater(H_tail = H_tail)

    # ── Hydro turbine  (H → Mech) ────────────────────────────────────
    @named turbine   = HydroTurbine(
        H0 = H0, Q0 = Q0, P_base = P_base, omega_0 = omega_0,
    )

    # ── Mechanical / electrical  (Mech → Elec) ───────────────────────
    @named sensor    = SpeedSensor(omega_0 = omega_0)
    @named governor  = SpeedGovernor(R = R_gov, T1 = T1_gov, T3 = T3_gov)
    @named generator = ClassicalGenerator(
        H = H_gen, D_damp = D_damp, E_prime = E_prime,
        X_d_prime = X_d, omega_0 = omega_0, P_base = P_base,
    )
    @named infbus    = InfiniteBus()

    # ── Thermal domain  (Elec → Thermal, parametric) ─────────────────
    @named cable_th  = CableThermalModel(P_loss = P_cable, S_base = P_base)

    eqs = [
        # Hydraulic chain
        connect(reservoir.port,  penstock.port_a),
        connect(penstock.port_b, turbine.inlet),
        connect(turbine.outlet,  tailwater.port),
        # Shaft: turbine drives generator; sensor taps the same shaft
        connect(turbine.shaft, generator.shaft, sensor.shaft),
        # Control: sensor → governor → turbine gate; sensor → turbine damping
        connect(sensor.omega_out,  governor.speed_in),
        connect(sensor.omega_out,  turbine.speed_in),
        connect(governor.gate_out, turbine.gate_in),
        # Electrical: generator feeds infinite bus
        connect(generator.terminal, infbus.terminal),
        # Thermal domain is standalone (P_loss set via parameter)
    ]

    return ODESystem(
        eqs, t;
        name    = name,
        systems = [
            reservoir, penstock, tailwater,
            turbine, sensor, governor,
            generator, infbus,
            cable_th,
        ],
    )
end
