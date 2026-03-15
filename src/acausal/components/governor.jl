# ============================================================
# file: src/acausal/components/governor.jl
# purpose: Acausal speed governor coupling a RealInput (speed deviation)
#          to a RealOutput (gate position command).
#          Implements a simplified IEEEG1-style two-state PI governor.
# milestone: M5
#
# Model description
# -----------------
# The SpeedGovernor reads the per-unit speed deviation Δω from a SpeedSensor
# (or any RealInput) and computes a gate position command G via:
#
#   State equations:
#     T1 · dx1/dt = −(1/R) · Δω − x1      [pilot valve, proportional to droop error]
#     T3 · dx2/dt = x1 + Pref − x2         [gate servo]
#     G = x2                               [gate position, no limits in this version]
#
# Transfer function (from Δω to G, with Pref = const):
#   G(s) ≈ −(1/R) / [(1 + T1·s) · (1 + T3·s)]
#
# Reference: IEEE Std 1207-2011 §6; Kundur (1994) §11.2
#
# Note: Gate limits (Pmin, Pmax) create a non-smooth ODE.  They are
# documented as parameters for future use (M7 full IEEEG1) but are not
# applied here to keep the symbolic model index-1 and smooth.
# ============================================================


"""
    SpeedGovernor

Acausal two-state speed governor.

Receives per-unit speed deviation `Δω` from a `RealInput` and outputs gate
position command `G` via a `RealOutput`.  Implements a simplified IEEEG1
structure: droop proportional feedback through a pilot-valve lag, followed
by a gate servo.

**State equations**
```
T1 · ẋ₁ = −(1/R) · Δω − x₁        [droop error → pilot valve state]
T3 · ẋ₂ = x₁ + Pref − x₂           [pilot valve → gate servo]
gate_out.u = x₂                     [gate position]
```

**Parameters**
- `R`    : Permanent speed droop [pu/pu]  (default 0.05 = 5 %)
- `T1`   : Pilot valve (speed relay) time constant [s]  (default 0.1)
- `T3`   : Gate servo time constant [s]  (default 0.3)
- `Pmax` : Maximum gate opening [pu]  (default 1.05; note below)
- `Pmin` : Minimum gate opening [pu]  (default 0.0; note below)
- `Pref` : Power / gate reference setpoint [pu]  (default 1.0)

**Note on limits** `Pmin`/`Pmax` are stored as parameters for documentation
and future use (M7 full IEEEG1), but are not enforced here.  Enforcing them
requires smooth saturation logic; at M5 the model is intentionally smooth.

**Ports**
- `speed_in :: RealInput`  — pu speed deviation Δω from SpeedSensor
- `gate_out :: RealOutput` — gate position command G [pu] to HydroTurbine

**States**
- `x1(t)` : Pilot valve state [pu]
- `x2(t)` : Gate servo state [pu]

**Steady state** (Δω = 0):  x1_ss = 0, x2_ss = Pref, G = Pref.
**Initialization** Set `x1 => 0.0, x2 => Pref_value` to start at equilibrium.
"""
@mtkmodel SpeedGovernor begin
    @parameters begin
        R    = 0.05,  [description = "Permanent speed droop [pu/pu]"]
        T1   = 0.1,   [description = "Pilot valve time constant [s]"]
        T3   = 0.3,   [description = "Gate servo time constant [s]"]
        Pmax = 1.05,  [description = "Maximum gate opening [pu] (documented; not enforced at M5)"]
        Pmin = 0.0,   [description = "Minimum gate opening [pu] (documented; not enforced at M5)"]
        Pref = 1.0,   [description = "Power reference setpoint [pu]"]
    end
    @variables begin
        x1(t) = 0.0, [description = "Pilot valve state [pu]"]
        x2(t) = 1.0, [description = "Gate servo state [pu]"]
    end
    @components begin
        speed_in = RealInput()
        gate_out = RealOutput()
    end
    @equations begin
        # Pilot valve: responds to droop-corrected speed error
        T1 * D(x1) ~ -(1 / R) * speed_in.u - x1
        # Gate servo: integrates pilot valve output toward reference
        T3 * D(x2) ~ x1 + Pref - x2
        # Gate output (smooth; limits deferred to M7)
        gate_out.u ~ x2
    end
end
