# ============================================================
# file: src/acausal/components/pipe.jl
# purpose: Acausal hydraulic pipe components.
# milestone: M5
#
# Components
# ----------
#   HydraulicPipe       — incompressible momentum equation (inertia + friction)
#   HydraulicResistor   — quasi-steady friction only (no inertia; for slow dynamics)
#
# Physical basis — HydraulicPipe
# --------------------------------
# For a uniform, incompressible pipe flow, the momentum equation is:
#
#   dQ/dt = (g·A/L)·(H_a − H_b) − (f·L)/(2·g·D·A²)·Q·|Q|
#
# where:
#   H_a, H_b : piezometric head at inlet and outlet [m]
#   Q        : volumetric flow rate [m³/s]
#   g        : gravitational acceleration = 9.81 [m/s²]
#   A        : cross-sectional area [m²]
#   L        : pipe length [m]
#   f        : Darcy-Weisbach friction factor [-]
#   D        : pipe (hydraulic) diameter [m]
#
# The first term represents the driving head (pressure gradient),
# the second term is the Darcy-Weisbach friction loss.
#
# The coefficient L/(g·A) = T_w / (ω₀ · Q₀) is related to the water
# starting time T_w = L·Q₀/(g·H₀·A).
#
# Derivation reference: Wylie & Streeter (1993) §5.2;
#                        IEEE 1207-2011 Annex B
# ============================================================

const _g_gravity = 9.81   # [m/s²] — local module constant for readability

"""
    HydraulicPipe

Acausal hydraulic pipe with flow inertia and Darcy-Weisbach friction.

**State equation** (Q as the single ODE state):
```
dQ/dt = (g·A/L)·(H_a − H_b) − (f·L)/(2·g·D·A²)·Q·|Q|
```

**Parameters**
- `L`     : Pipe length [m]  (default 500.0)
- `A`     : Cross-sectional area [m²]  (default 3.14 ≈ π·(1m)²)
- `f`     : Darcy-Weisbach friction factor [-]  (default 0.02)
- `D_hyd` : Hydraulic diameter [m]  (default 2.0)
- `Q0`    : Initial flow guess [m³/s]  (default 30.0)

**Ports**
- `port_a :: HydraulicPort` — upstream inlet  (+Q flows in)
- `port_b :: HydraulicPort` — downstream outlet (+Q flows out from network side)

**Steady-state** (dQ/dt = 0):
```
Q_ss = √[ (2·g²·A³·D·ΔH) / (f·L²) ]   where ΔH = H_a − H_b
```

**Initialization** Set `Q => Q_ss` (computed from `smib_equilibrium_angle()` or
by solving the steady-state expression above).  MTK's symbolic initialization
can compute Q_ss automatically if ΔH is known.

**Research gap** G3: Initialization of Q when ΔH is an implicit function of
operating point (e.g., turbine head) requires iterative or homotopy methods.

**Water starting time**
```
T_w = L · Q₀ / (g · H₀ · A)
```
where H₀ is the nominal head.  Longer T_w → stronger hydraulic-mechanical
coupling instability → important for governor stability analysis.
"""
@mtkmodel HydraulicPipe begin
    @parameters begin
        L     = 500.0, [description = "Pipe length [m]"]
        A     = 3.14,  [description = "Cross-sectional area [m²]"]
        f     = 0.02,  [description = "Darcy-Weisbach friction factor [-]"]
        D_hyd = 2.0,   [description = "Hydraulic diameter [m]"]
    end
    @variables begin
        Q(t) = 30.0, [description = "Volumetric flow rate [m³/s]"]
    end
    @components begin
        port_a = HydraulicPort()
        port_b = HydraulicPort()
    end
    @equations begin
        # Flow conservation: Q enters at port_a and leaves at port_b
        port_a.Q ~  Q
        port_b.Q ~ -Q
        # Momentum equation (incompressible, uniform cross-section)
        D(Q) ~ (_g_gravity * A / L) * (port_a.H - port_b.H) -
               (f * L) / (2 * _g_gravity * D_hyd * A^2) * Q * abs(Q)
    end
end


"""
    HydraulicResistor

Quasi-static hydraulic resistance (no flow inertia).

Models the head loss through a pipe segment as a purely algebraic
Darcy-Weisbach relationship:
```
ΔH = (f·L)/(2·g·D·A²) · Q · |Q|
```

Use this instead of `HydraulicPipe` when:
- The pipe is short (T_w ≪ simulation time scale)
- Only steady-state pressure drops are important
- The system is governed by turbine dynamics, not pipe dynamics

**Parameters** Same as `HydraulicPipe`.

**Note** Because there is no ODE state, the system may require a downstream
or upstream pressure boundary to determine Q uniquely.
"""
@mtkmodel HydraulicResistor begin
    @parameters begin
        L     = 500.0, [description = "Pipe length [m]"]
        A     = 3.14,  [description = "Cross-sectional area [m²]"]
        f     = 0.02,  [description = "Darcy-Weisbach friction factor [-]"]
        D_hyd = 2.0,   [description = "Hydraulic diameter [m]"]
    end
    @variables begin
        Q(t) = 30.0, [description = "Volumetric flow rate [m³/s]"]
    end
    @components begin
        port_a = HydraulicPort()
        port_b = HydraulicPort()
    end
    @equations begin
        port_a.Q ~  Q
        port_b.Q ~ -Q
        # Algebraic Darcy-Weisbach: no D(Q) term
        port_a.H - port_b.H ~ (f * L) / (2 * _g_gravity * D_hyd * A^2) * Q * abs(Q)
    end
end
