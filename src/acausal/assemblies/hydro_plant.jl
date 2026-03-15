# ============================================================
# file: src/acausal/assemblies/hydro_plant.jl
# purpose: Full hydropower plant assembly including:
#   upstream reservoir, headrace tunnel, open surge tank,
#   penstock, Francis turbine, speed governor, synchronous
#   generator, tailwater, and infinite bus.
#
# The surge tank sits at the headrace/penstock junction, modelled via
# a three-way connect():
#   connect(headrace.port_b, penstock.port_a, surge_tank.port)
#
# Tests: Hypothesis H1 (composability), H3 (water hammer / surge),
#        Benchmark B7 (surge tank oscillation).
# milestone: M5
# ============================================================


"""
    hydro_plant_system(; kwargs...) -> ODESystem

Build and return an `ODESystem` for a full hydropower plant including a
surge tank between the headrace tunnel and the penstock.

The assembly comprises:
- `reservoir`   : `Reservoir`        — upstream constant-head boundary
- `headrace`    : `HydraulicPipe`    — long headrace tunnel (triggers surge)
- `surge_tank`  : `SurgeTank`        — open standpipe at headrace/penstock junction
- `penstock`    : `HydraulicPipe`    — steeper penstock (shorter, higher velocity)
- `turbine`     : `HydroTurbine`     — simplified nonlinear IEEE turbine
- `tailwater`   : `Tailwater`        — downstream constant-head boundary
- `sensor`      : `SpeedSensor`      — shaft speed sensor
- `governor`    : `SpeedGovernor`    — two-state droop governor
- `generator`   : `ClassicalGenerator`
- `infbus`      : `InfiniteBus`

**Hydraulic topology**
```
reservoir -> headrace -> [junction] -> penstock -> turbine -> tailwater
                              |
                         surge_tank
```
The junction is modelled as:
```julia
connect(headrace.port_b, penstock.port_a, surge_tank.port)
```

**Keyword arguments** (all optional):
- `H_res`    : Reservoir head [m]  (default 300.0)
- `H_tail`   : Tailwater head [m]  (default 10.0)
- `L_head`   : Headrace length [m]  (default 2000.0)
- `A_head`   : Headrace cross-section [m^2]  (default 12.0)
- `f_head`   : Headrace friction factor [-]  (default 0.015)
- `D_head`   : Headrace hydraulic diameter [m]  (default 3.9)
- `A_surge`  : Surge tank area [m^2]  (default 50.0)
- `H_s0`     : Surge tank initial level [m]  (default 250.0)
- `R_surge`  : Surge tank throttle resistance [s^2/m^5]  (default 0.05)
- `L_pen`    : Penstock length [m]  (default 300.0)
- `A_pen`    : Penstock cross-section [m^2]  (default 3.14)
- `f_pen`    : Penstock friction factor [-]  (default 0.02)
- `D_pen`    : Penstock hydraulic diameter [m]  (default 2.0)
- `At`       : Turbine gain [pu]  (default 1.1)
- `D_turb`   : Turbine self-damping [pu]  (default 0.5)
- `H0`       : Turbine nominal net head [m]  (default 290.0)
- `Q0`       : Turbine nominal flow [m^3/s]  (default 30.0)
- `P_base`   : Machine base power [W]  (default 100e6)
- `omega_0`  : Synchronous speed [rad/s]  (default 314.159...)
- `R_gov`    : Governor droop [pu/pu]  (default 0.05)
- `T1_gov`   : Governor pilot valve time constant [s]  (default 0.1)
- `T3_gov`   : Governor servo time constant [s]  (default 0.3)
- `Pref`     : Governor power reference [pu]  (default 1.0)
- `H_gen`    : Generator inertia constant [s]  (default 5.0)
- `D_damp`   : Generator damping [pu]  (default 0.1)
- `E_prime`  : Generator internal voltage [pu]  (default 1.05)
- `X_d`      : Generator d-axis transient reactance [pu]  (default 0.3)
- `Vmag_inf` : Infinite bus voltage [pu]  (default 1.0)
- `theta_inf`: Infinite bus angle [rad]  (default 0.0)
- `name`     : ODESystem name (default `:hydro_plant`)

**Returns** An unstructurally-simplified `ODESystem`.  Call
`structural_simplify(sys)` before building an `ODEProblem`.
"""
function hydro_plant_system(;
    H_res    = 300.0,
    H_tail   = 10.0,
    L_head   = 2000.0,
    A_head   = 12.0,
    f_head   = 0.015,
    D_head   = 3.9,
    A_surge  = 50.0,
    H_s0     = 250.0,
    R_surge  = 0.05,
    L_pen    = 300.0,
    A_pen    = 3.14,
    f_pen    = 0.02,
    D_pen    = 2.0,
    At       = 1.1,
    D_turb   = 0.5,
    H0       = 290.0,
    Q0       = 30.0,
    P_base   = 100e6,
    omega_0  = 314.159265358979,
    R_gov    = 0.05,
    T1_gov   = 0.1,
    T3_gov   = 0.3,
    Pref     = 1.0,
    H_gen    = 5.0,
    D_damp   = 0.1,
    E_prime  = 1.05,
    X_d      = 0.3,
    Vmag_inf = 1.0,
    theta_inf = 0.0,
    name     = :hydro_plant,
)
    @named reservoir  = Reservoir(H_res = H_res)
    @named headrace   = HydraulicPipe(L = L_head, A = A_head, f = f_head, D_hyd = D_head)
    @named surge_tank = SurgeTank(A_s = A_surge, H_s0 = H_s0, R_s = R_surge)
    @named penstock   = HydraulicPipe(L = L_pen, A = A_pen, f = f_pen, D_hyd = D_pen)
    @named turbine    = HydroTurbine(
        At = At, D_turb = D_turb, H0 = H0, Q0 = Q0,
        P_base = P_base, omega_0 = omega_0,
    )
    @named tailwater  = Tailwater(H_tail = H_tail)
    @named sensor     = SpeedSensor(omega_0 = omega_0)
    @named governor   = SpeedGovernor(R = R_gov, T1 = T1_gov, T3 = T3_gov, Pref = Pref)
    @named generator  = ClassicalGenerator(
        H = H_gen, D_damp = D_damp, E_prime = E_prime,
        X_d_prime = X_d, omega_0 = omega_0, P_base = P_base,
    )
    @named infbus     = InfiniteBus(Vmag_ref = Vmag_inf, theta_ref = theta_inf)

    eqs = [
        # Hydraulic chain: reservoir -> headrace -> surge junction -> penstock -> turbine -> tailwater
        connect(reservoir.port, headrace.port_a),
        connect(headrace.port_b, penstock.port_a, surge_tank.port),  # T-junction with surge tank
        connect(penstock.port_b, turbine.inlet),
        connect(turbine.outlet,  tailwater.port),
        # Mechanical shaft coupling
        connect(turbine.shaft, generator.shaft, sensor.shaft),
        # Governor control loop
        connect(sensor.omega_out, governor.speed_in),
        connect(sensor.omega_out, turbine.speed_in),
        connect(governor.gate_out, turbine.gate_in),
        # Electrical interface
        connect(generator.terminal, infbus.terminal),
    ]

    return ODESystem(
        eqs, t;
        name    = name,
        systems = [reservoir, headrace, surge_tank, penstock, turbine, tailwater,
                   sensor, governor, generator, infbus],
    )
end
