# ============================================================
# file: src/acausal/connectors/rotational.jl
# purpose: Mechanical rotational domain connector.
# milestone: M5
#
# Physical basis
# --------------
# Follows the Modelica / bond-graph convention for rotational mechanics:
#
#   Effort variable : phi — angular position [rad]
#   Flow variable   : tau — torque [N·m]
#
# Instantaneous mechanical power = tau · dφ/dt = tau · ω  [W]
#
# Kirchhoff analogies enforced by connect():
#   Effort law : at every connection, all phi values are equal (rigid coupling).
#   Flow law   : Στau = 0  (torque balance, Newton's 3rd law).
#
# Why phi rather than omega?
# Using phi (angle) as the effort variable follows Modelica RSL convention.
# Angular velocity ω = D(phi) appears as an internal variable or derived
# quantity within each component.  This gives correct integration semantics
# (integrating torque in time gives angular momentum).
#
# Reference: Modelica Mechanics.Rotational library; Kundur (1994) §4
# ============================================================

"""
    RotationalPort

Acausal connector for mechanical rotational dynamics.

| Variable  | Unit  | Type   | Description              |
|-----------|-------|--------|--------------------------|
| `phi(t)`  | rad   | Effort | Angular position         |
| `tau(t)`  | N·m   | Flow   | Torque (+tau = into port)|

**Connection rules** (enforced by `connect()`):
- All connected `phi` values are equated (rigid mechanical coupling).
- Sum of all connected `tau` values equals zero (torque balance).
"""
@connector RotationalPort begin
    phi(t)
    tau(t), [connect = Flow]
end
