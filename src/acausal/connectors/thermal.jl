# ============================================================
# file: src/acausal/connectors/thermal.jl
# purpose: Thermal domain connector for acausal multiphysics models.
# milestone: M5
#
# Physical basis
# --------------
# Lumped thermal network connector (Cengel & Ghajar §3.1):
#
#   Effort variable : T — temperature [K]
#   Flow variable   : Q_dot — heat flow rate [W]
#
# Kirchhoff analogies enforced by connect():
#   Thermal KVL (effort): all connected T values are equal (isothermal node).
#   Thermal KCL (flow):   ΣQ_dot = 0  (energy balance at thermal node).
#
# Applications: cable thermal model (Joule heating), transformer cooling,
#               machine loss → temperature rise coupling.
# ============================================================

"""
    ThermalPort

Acausal thermal connector.

| Variable    | Unit | Type   | Description                   |
|-------------|------|--------|-------------------------------|
| `T(t)`      | K    | Effort | Node temperature              |
| `Q_dot(t)`  | W    | Flow   | Heat flow rate (+ = into node)|
"""
@connector ThermalPort begin
    T(t)
    Q_dot(t), [connect = Flow]
end
