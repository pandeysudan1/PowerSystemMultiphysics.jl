# ============================================================
# file: src/acausal/connectors/electrical.jl
# purpose: Electrical domain connectors for acausal power system models.
# milestone: M5
#
# Physical basis
# --------------
# Single-phase lumped circuit connector:
#
#   Effort variable : V — voltage [pu]
#   Flow variable   : I — current [pu]
#
# Kirchhoff analogies enforced by connect():
#   KVL (effort): all connected V values are equal.
#   KCL (flow):   ΣI = 0  (current balance at node).
#
# Per-unit convention: V_base = V_rated, I_base = S_base / V_base.
#
# Additional connectors provided:
#   PhasorPin  — dq-frame (Vd, Vq, Id, Iq) for generator interfaces
#   BusPin     — (Vmag, theta, P_inj, Q_inj) for power flow interfaces
#
# Reference: Kundur (1994) §5; IEEE Std 1110-2002
# ============================================================

"""
    ElectricalPin

Acausal single-phase electrical connector.

| Variable | Unit | Type   | Description            |
|----------|------|--------|------------------------|
| `V(t)`   | pu   | Effort | Voltage at node        |
| `I(t)`   | pu   | Flow   | Current (+I = into pin)|
"""
@connector ElectricalPin begin
    V(t)
    I(t), [connect = Flow]
end


"""
    PhasorPin

Acausal dq-frame phasor connector for synchronous machine interfaces.

| Variable  | Unit | Type   | Description              |
|-----------|------|--------|--------------------------|
| `Vd(t)`   | pu   | Effort | d-axis voltage           |
| `Vq(t)`   | pu   | Effort | q-axis voltage           |
| `Id(t)`   | pu   | Flow   | d-axis current (into pin)|
| `Iq(t)`   | pu   | Flow   | q-axis current (into pin)|
"""
@connector PhasorPin begin
    Vd(t)
    Vq(t)
    Id(t), [connect = Flow]
    Iq(t), [connect = Flow]
end


"""
    BusPin

Power-flow bus connector carrying phasor voltage and power injection.

| Variable    | Unit | Type   | Description                     |
|-------------|------|--------|---------------------------------|
| `Vmag(t)`   | pu   | Effort | Voltage magnitude               |
| `theta(t)`  | rad  | Effort | Voltage phase angle             |
| `P_inj(t)`  | pu   | Flow   | Active power injection          |
| `Q_inj(t)`  | pu   | Flow   | Reactive power injection        |
"""
@connector BusPin begin
    Vmag(t)
    theta(t)
    P_inj(t), [connect = Flow]
    Q_inj(t), [connect = Flow]
end
