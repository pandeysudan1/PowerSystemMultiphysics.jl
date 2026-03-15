# ============================================================
# file: src/acausal/assemblies/smib_hydro.jl
# purpose: Pre-assembled single-machine-infinite-bus (SMIB) hydropower
#          system.  Connects all acausal M5 components into a complete
#          closed-loop multiphysics model:
#
#   Reservoir -> HydraulicPipe -> HydroTurbine -> ClassicalGenerator
#       (hydraulic)               (hydraulic+mech)   (mech+electrical)
#
#   SpeedGovernor <-- SpeedSensor <-- generator/turbine shaft
#   SpeedGovernor --> gate_in --> HydroTurbine
#   HydroTurbine.outlet --> Tailwater
#   ClassicalGenerator.terminal <--> InfiniteBus
#
# Benchmark case B6; tests Hypothesis H1 (acausal composability).
# milestone: M5
# ============================================================


"""
    smib_hydro_system(; kwargs...) -> ODESystem

Build and return an `ODESystem` for a single-machine-infinite-bus (SMIB)
hydropower plant.

The assembly comprises:
- `reservoir`  : `Reservoir`         — upstream constant-head boundary
- `penstock`   : `HydraulicPipe`     — penstock with inertia and friction
- `turbine`    : `HydroTurbine`      — simplified nonlinear IEEE turbine
- `tailwater`  : `Tailwater`         — downstream constant-head boundary
- `sensor`     : `SpeedSensor`       — reads shaft speed deviation [pu]
- `governor`   : `SpeedGovernor`     — two-state droop speed governor
- `generator`  : `ClassicalGenerator`— classical swing-equation generator
- `infbus`     : `InfiniteBus`       — infinite bus electrical boundary

**Connections**
```
reservoir.port  -> penstock.port_a
penstock.port_b -> turbine.inlet
turbine.outlet  -> tailwater.port
turbine.shaft   -- generator.shaft -- sensor.shaft   (multi-way)
sensor.omega_out -> governor.speed_in
sensor.omega_out -> turbine.speed_in
governor.gate_out -> turbine.gate_in
generator.terminal -- infbus.terminal
```

**Keyword arguments** (all optional, with physical defaults):
- `H_res`   : Reservoir head [m]  (default 300.0)
- `H_tail`  : Tailwater head [m]  (default 10.0)
- `L_pen`   : Penstock length [m]  (default 500.0)
- `A_pen`   : Penstock cross-section [m^2]  (default 3.14)
- `f_pen`   : Friction factor [-]  (default 0.02)
- `D_pen`   : Hydraulic diameter [m]  (default 2.0)
- `At`      : Turbine gain [pu]  (default 1.1)
- `D_turb`  : Turbine self-damping [pu]  (default 0.5)
- `H0`      : Turbine nominal net head [m]  (default 290.0 = H_res - H_tail)
- `Q0`      : Turbine nominal flow [m^3/s]  (default 30.0)
- `P_base`  : Machine base power [W]  (default 100e6)
- `omega_0` : Synchronous speed [rad/s]  (default 314.159...)
- `R_gov`   : Governor droop [pu/pu]  (default 0.05)
- `T1_gov`  : Governor pilot valve time constant [s]  (default 0.1)
- `T3_gov`  : Governor servo time constant [s]  (default 0.3)
- `Pref`    : Governor power reference [pu]  (default 1.0)
- `H_gen`   : Generator inertia constant [s]  (default 5.0)
- `D_damp`  : Generator damping [pu]  (default 0.1)
- `E_prime` : Generator internal voltage [pu]  (default 1.05)
- `X_d`     : Generator d-axis transient reactance [pu]  (default 0.3)
- `Vmag_inf`: Infinite bus voltage magnitude [pu]  (default 1.0)
- `theta_inf`: Infinite bus angle [rad]  (default 0.0)
- `name`    : ODESystem name (default `:smib_hydro`)

**Returns** An unstructurally-simplified `ODESystem`.  Call
`structural_simplify(sys)` before building an `ODEProblem`.

**Initial conditions — important note**

After `structural_simplify`, the state `turbine.h` is promoted by DAE
index reduction and must be referenced through the SIMPLIFIED system `ssys`
(not the original `sys`) to obtain the correct symbolic variable.  All other
states also work correctly through `ssys`.  Use `ssys.*` for all u0 entries.

The equilibrium values depend on the `HydraulicPipe` momentum equation.
Given default parameters, the true steady-state satisfies:
```
h_ss  = gAL*(H_res - H_tail) / (K_f*Q0^2 + gAL*H0)
Q_ss  = Q0 * sqrt(h_ss)
Pm_ss = At * sqrt(h_ss) * h_ss
delta = asin(Pm_ss * X_d / (E_prime * V_inf))
```
where `gAL = g*A/L`, `K_f = f*L/(2*g*D*A^2)` (pipe coefficients).

**Typical usage**
```julia
sys  = smib_hydro_system()
ssys = structural_simplify(sys)

# Compute equilibrium (default parameters)
g=9.81; A=3.14; L=500.0; f=0.02; D_hyd=2.0
K_f  = f*L/(2*g*D_hyd*A^2)
gAL  = g*A/L
h_ss = gAL*290 / (K_f*900 + gAL*290)   # 290 = H_res - H_tail = H0
Q_ss = 30.0 * sqrt(h_ss)
Pm_ss = 1.1 * sqrt(h_ss) * h_ss
delta_ss = asin(Pm_ss * 0.3 / (1.05 * 1.0))

u0 = [
    ssys.penstock.Q       => Q_ss,
    ssys.turbine.h        => h_ss,   # must use ssys (index-reduced state)
    ssys.generator.delta  => delta_ss,
    ssys.generator.omega  => 0.0,
    ssys.governor.x1      => 0.0,
    ssys.governor.x2      => 1.0,
]
prob = ODEProblem(ssys, u0, (0.0, 30.0))
sol  = solve(prob, Rodas5P())
```
"""
function smib_hydro_system(;
    H_res    = 300.0,
    H_tail   = 10.0,
    L_pen    = 500.0,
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
    name     = :smib_hydro,
)
    @named reservoir  = Reservoir(H_res = H_res)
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
        # Hydraulic chain: reservoir -> penstock -> turbine -> tailwater
        connect(reservoir.port, penstock.port_a),
        connect(penstock.port_b, turbine.inlet),
        connect(turbine.outlet,  tailwater.port),
        # Mechanical shaft: turbine drives generator; sensor taps at shaft
        connect(turbine.shaft, generator.shaft, sensor.shaft),
        # Control loop: sensor -> governor -> turbine gate
        connect(sensor.omega_out, governor.speed_in),
        connect(sensor.omega_out, turbine.speed_in),
        connect(governor.gate_out, turbine.gate_in),
        # Electrical: generator feeds infinite bus
        connect(generator.terminal, infbus.terminal),
    ]

    return ODESystem(
        eqs, t;
        name    = name,
        systems = [reservoir, penstock, turbine, tailwater,
                   sensor, governor, generator, infbus],
    )
end
