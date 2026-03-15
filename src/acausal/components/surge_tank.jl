# ============================================================
# file: src/acausal/components/surge_tank.jl
# purpose: Acausal open surge tank (standpipe) component for hydropower.
#          Acts as a pressure-relief / water-storage shunt at the junction
#          between the headrace tunnel and the penstock.
# milestone: M5
#
# Physical model
# --------------
# An open surge tank is a vertical standpipe connected to the hydraulic
# conduit.  Its free water surface provides a near-constant head boundary
# for slow dynamics while absorbing or releasing water during transients.
#
# The tank connects at a SINGLE HydraulicPort.  At this port:
#   - The piezometric head equals the free-surface level plus the throttle
#     pressure loss across the inlet orifice:
#       port.H = H_s + R_s * port.Q * abs(port.Q)
#   - The mass balance: the water level changes at rate port.Q / A_s
#       A_s * dH_s/dt = port.Q
#
# Topology in a full hydro plant:
#   headrace.port_b ---- [junction] ---- penstock.port_a
#                              |
#                         surge_tank.port
#
# The junction is modelled by multi-way connect():
#   connect(headrace.port_b, penstock.port_a, surge_tank.port)
# MTK enforces:
#   headrace.port_b.H = penstock.port_a.H = surge_tank.port.H
#   headrace.port_b.Q + penstock.port_a.Q + surge_tank.port.Q = 0
# The surge tank pressure equation then determines H_s and the flow
# splitting between penstock and surge tank.
#
# Reference: Wylie & Streeter (1993) §7; IEC 60193 Annex C
# ============================================================


"""
    SurgeTank

Open surge tank (standpipe) for hydropower transient analysis.

A one-port shunt component: the free water surface absorbs flow and
provides a pressure boundary.  Connects to a hydraulic junction via a
single `HydraulicPort`.

**Model equations**
```
A_s * dH_s/dt = port.Q                          (mass balance)
port.H  = H_s + R_s * port.Q * abs(port.Q)      (throttle + free surface)
```

**Parameters**
- `A_s`  : Surge tank cross-sectional area [m^2]  (default 50.0)
- `H_s0` : Initial (steady-state) water level [m]  (default 250.0)
- `R_s`  : Throttle resistance coefficient [s^2/m^5]  (default 0.1)

**Port**
- `port :: HydraulicPort` -- junction connection (single-port shunt)

**State**
- `H_s(t)` : Free water surface elevation [m]

**Initialization** Set `H_s => H_s0_operating`.  At steady state `port.Q = 0`.

**Typical connection** (multi-way connect at headrace/penstock junction):
```julia
connect(headrace.port_b, penstock.port_a, surge_tank.port)
```
"""
@mtkmodel SurgeTank begin
    @parameters begin
        A_s  = 50.0,   [description = "Surge tank cross-sectional area [m^2]"]
        H_s0 = 250.0,  [description = "Initial steady-state water level [m]"]
        R_s  = 0.1,    [description = "Throttle resistance coefficient [s^2/m^5]"]
    end
    @variables begin
        H_s(t) = 250.0, [description = "Free water surface elevation [m]"]
    end
    @components begin
        port = HydraulicPort()
    end
    @equations begin
        # Pressure at junction: free surface + throttle loss
        port.H ~ H_s + R_s * port.Q * abs(port.Q)
        # Mass balance: level rate = inflow / area
        A_s * D(H_s) ~ port.Q
    end
end
