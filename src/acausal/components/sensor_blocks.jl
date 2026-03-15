# ============================================================
# file: src/acausal/components/sensor_blocks.jl
# purpose: Ideal sensor components that measure physical quantities
#          from acausal ports and expose them as causal RealOutput signals.
# milestone: M5
#
# Components
# ----------
#   SpeedSensor          — reads D(phi) from a RotationalPort, outputs pu
#                          speed deviation via RealOutput (zero torque load)
#   HydraulicHeadSensor  — reads H from a HydraulicPort, outputs via
#                          RealOutput (zero flow load)
#
# Sign / unit conventions
# -----------------------
# SpeedSensor
#   In ClassicalGenerator the shaft angle phi = delta (rotor angle), and
#   D(delta) = omega_0 * omega_dev.  Therefore:
#     omega_dev = D(shaft.phi) / omega_0
#   The output omega_out.u is the pu speed deviation (dimensionless).
#   The sensor imposes no torque load: shaft.tau = 0.
#
# HydraulicHeadSensor
#   Reads the piezometric head at the port.  Imposes zero flow: port.Q = 0,
#   so it does not disturb the hydraulic network.
# ============================================================


# ------------------------------------------------------------------ #
#  SpeedSensor                                                        #
# ------------------------------------------------------------------ #
"""
    SpeedSensor

Ideal rotational speed sensor.

Reads the angular velocity from a `RotationalPort` and converts it to a
per-unit speed deviation signal on a `RealOutput`.

**Conversion**
```
ω_dev [pu] = D(shaft.phi) / ω₀
```
where `D(shaft.phi)` is the rate of change of the shared rotor angle.
In a `ClassicalGenerator` connection, `shaft.phi = δ` and
`D(δ) = ω₀ · Δω`, so the output equals the pu speed deviation Δω.

**Parameters**
- `omega_0` : Synchronous angular speed [rad/s]  (default 2π·50)

**Ports**
- `shaft     :: RotationalPort` — reads angle rate; applies zero torque
- `omega_out :: RealOutput`    — pu speed deviation [-]

**Initialization** No states.  The output is purely algebraic.
"""
@mtkmodel SpeedSensor begin
    @parameters begin
        omega_0 = 314.159265358979, [description = "Synchronous angular speed [rad/s]"]
    end
    @variables begin
        omega_dev(t), [description = "Per-unit speed deviation [-]"]
    end
    @components begin
        shaft     = RotationalPort()
        omega_out = RealOutput()
    end
    @equations begin
        omega_dev   ~ D(shaft.phi) / omega_0
        omega_out.u ~ omega_dev
        shaft.tau   ~ 0.0   # ideal sensor: zero torque load
    end
end


# ------------------------------------------------------------------ #
#  HydraulicHeadSensor                                                #
# ------------------------------------------------------------------ #
"""
    HydraulicHeadSensor

Ideal hydraulic head (pressure) sensor.

Reads the piezometric head `H` at a `HydraulicPort` and exposes it as a
causal `RealOutput` signal.  Imposes zero flow so it does not disturb the
hydraulic network.

**Port**
- `port  :: HydraulicPort` — reads head; applies zero flow
- `H_out :: RealOutput`   — piezometric head [m]
"""
@mtkmodel HydraulicHeadSensor begin
    @components begin
        port  = HydraulicPort()
        H_out = RealOutput()
    end
    @equations begin
        H_out.u ~ port.H
        port.Q  ~ 0.0   # ideal sensor: zero flow
    end
end
