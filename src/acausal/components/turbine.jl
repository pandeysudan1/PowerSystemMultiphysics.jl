# ============================================================
# file: src/acausal/components/turbine.jl
# purpose: Acausal hydro turbine component coupling the hydraulic
#          domain to the mechanical domain.
#          Implements the IEEE simplified nonlinear turbine model.
# milestone: M5
#
# Physical model
# --------------
# IEEE simplified nonlinear hydro turbine (IEEE Std 1207-2011 §5):
#
#   Net head:     h = (H_inlet − H_outlet) / H0          [pu]
#   Flow:         q = G · √h                              [pu]
#   Mech. power:  Pm = At · q · h − D_turb · Δω          [pu]
#   Torque:       T_m = Pm · P_base / ω₀                  [N·m]
#
# The turbine has two HydraulicPorts (inlet and outlet), allowing explicit
# connection to both the penstock (high head) and the tailwater (low head).
# Using the net head (H_inlet − H_outlet) avoids any implicit reference and
# makes the torque-power conversion physically exact at nominal speed.
#
# Shaft convention
# ----------------
# The turbine is a mechanical SOURCE.  Using the Modelica flow convention
# (positive tau = torque INTO the port), the turbine drives the shaft by
# imposing:
#   shaft.tau = −T_m   (torque flows OUT of turbine component)
# At connection with the generator: turbine.shaft.tau + gen.shaft.tau = 0
#   → gen.shaft.tau = +T_m  (generator RECEIVES positive torque) ✓
#
# Hydraulic convention
# --------------------
# Water flows INTO the turbine at the inlet (inlet.Q > 0) and OUT at
# the outlet (outlet.Q < 0 from turbine's perspective):
#   inlet.Q  =  Q0 · q    (flow into component — positive)
#   outlet.Q = −Q0 · q    (flow out of component — negative)
#
# Reference: IEEE Std 1207-2011; Kundur (1994) §11.1
# ============================================================


"""
    HydroTurbine

Acausal simplified nonlinear hydro turbine (IEEE Std 1207-2011).

Couples the hydraulic domain (`inlet`/`outlet` `HydraulicPort`s) to the
mechanical rotational domain (`shaft` `RotationalPort`).  Gate position is
received via a causal `RealInput`, and per-unit speed deviation is received
via a second `RealInput` for the self-damping term.

**Model equations**
```
h  = (inlet.H − outlet.H) / H0          [pu net head]
q  = G · √h                              [pu flow]
Pm = At · q · h − D_turb · Δω           [pu mechanical power]
T_m = Pm · P_base / ω₀                  [N·m shaft torque]
```

**Parameters**
- `At`      : Turbine gain [pu power / pu flow]  (default 1.1)
- `D_turb`  : Self-damping coefficient [pu]  (default 0.5)
- `H0`      : Nominal net head [m]  (default 300.0)
- `Q0`      : Nominal flow rate [m³/s]  (default 30.0)
- `P_base`  : Machine MVA base [W]  (default 100 MW)
- `omega_0` : Synchronous angular speed [rad/s]  (default 2π·50)

**Ports**
- `inlet    :: HydraulicPort` — penstock (high head)
- `outlet   :: HydraulicPort` — tailwater (low head)
- `shaft    :: RotationalPort` — mechanical output (drives generator)
- `gate_in  :: RealInput`    — gate position G [pu] from governor
- `speed_in :: RealInput`    — pu speed deviation Δω from speed sensor

**Algebraic variables**
- `G(t)`  : Gate opening [pu]
- `h(t)`  : Normalized net head [pu]
- `q(t)`  : Normalized flow rate [pu]
- `Pm(t)` : Mechanical power output [pu]

**Initialization** For a well-posed steady state:
- Provide `G0`, `H0_net` (net operating head) consistent with the turbine.
- `q0 = G0 * sqrt(H0_net / H0)`; `Pm0 = At * q0 * (H0_net / H0)`.
- Downstream system (generator swing equation) then sets the equilibrium.

**Limitation** The `sqrt(h)` term becomes imaginary if `h < 0`.  Ensure
that operating head is positive throughout the simulation (standard in
hydropower transient analysis for normal operating conditions).
"""
@mtkmodel HydroTurbine begin
    @parameters begin
        At      = 1.1,                [description = "Turbine gain [pu power / pu flow]"]
        D_turb  = 0.5,                [description = "Self-damping coefficient [pu]"]
        H0      = 300.0,              [description = "Nominal net head [m]"]
        Q0      = 30.0,               [description = "Nominal volumetric flow [m³/s]"]
        P_base  = 100e6,              [description = "Machine base power [W]"]
        omega_0 = 314.159265358979,   [description = "Synchronous angular speed [rad/s]"]
    end
    @variables begin
        G(t),  [description = "Gate opening [pu]"]
        h(t),  [description = "Normalized net head [pu]"]
        q(t),  [description = "Normalized flow [pu]"]
        Pm(t), [description = "Mechanical power output [pu]"]
    end
    @components begin
        inlet    = HydraulicPort()
        outlet   = HydraulicPort()
        shaft    = RotationalPort()
        gate_in  = RealInput()
        speed_in = RealInput()
    end
    @equations begin
        # Gate position from governor signal
        G ~ gate_in.u
        # Net head (normalised)
        h ~ (inlet.H - outlet.H) / H0
        # Flow through turbine runner: q = G * sqrt(h)
        q ~ G * sqrt(h)
        # Hydraulic mass balance: flow in at inlet, equal flow out at outlet
        inlet.Q  ~  Q0 * q
        outlet.Q ~ -Q0 * q
        # Mechanical power (self-damping reduces Pm when overspeeding)
        Pm ~ At * q * h - D_turb * speed_in.u
        # Shaft torque: turbine drives shaft (negative = flows out of component)
        shaft.tau ~ -(Pm * P_base / omega_0)
    end
end
