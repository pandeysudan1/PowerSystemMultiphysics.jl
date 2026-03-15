# ============================================================
# file: src/acausal/connectors/hydraulic.jl
# purpose: Hydraulic domain connector for acausal modeling.
# milestone: M5
#
# Physical basis
# --------------
# The hydraulic connector follows the power-port (bond-graph) convention
# for incompressible liquid flow:
#
#   Effort variable : H  — piezometric head [m]  (= p/(ρg) + z)
#   Flow variable   : Q  — volumetric flow rate [m³/s]
#
# Instantaneous hydraulic power = ρ·g·H·Q  [W]
#
# Kirchhoff analogies enforced by connect():
#   Effort law  : at every junction, all connected H values are equal.
#   Flow law    : at every junction, ΣQ = 0  (flow conservation).
#                 Sign convention: positive Q = flow INTO component.
#
# Reference: Wylie & Streeter (1993) §1.3
# ============================================================

"""
    HydraulicPort

Acausal connector for incompressible hydraulic flow.

| Variable | Unit  | Type   | Description                          |
|----------|-------|--------|--------------------------------------|
| `H(t)`   | m     | Effort | Piezometric head                     |
| `Q(t)`   | m³/s  | Flow   | Volumetric flow rate (+Q = into port)|

**Connection rules** (enforced by `connect()`):
- All connected `H` values are equated.
- Sum of all connected `Q` values equals zero.
"""
@connector HydraulicPort begin
    H(t)
    Q(t), [connect = Flow]
end
