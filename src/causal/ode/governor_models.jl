# ============================================================
# file: src/causal/ode/governor_models.jl
# purpose: Causal ODE models for speed governors (Path A).
#
# Physical context
# ----------------
# A speed governor senses frequency (speed) deviation and adjusts the
# mechanical power input to a turbine to restore the scheduled frequency.
# All models here are open-loop causal blocks: the input is the per-unit
# speed deviation ω [pu] and the output is a mechanical power reference
# P_m [pu].
#
# Implemented models
# ------------------
#   DroopGovernor    — first-order proportional governor (droop control)
#   IEEEG1Governor   — simplified IEEEG1 two-state lead-lag governor
#                      (full limits and saturation deferred to M7)
#
# Reference:
#   IEEE Std 1207-2011 (governor models)
#   Kundur (1994) §11.2
#   Kundur & Paserba (2004) governor benchmark
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  DroopGovernor                                                      #
# ------------------------------------------------------------------ #
"""
    DroopGovernor

Simplified first-order speed governor with droop characteristic.

**Block diagram**
```
              1/R
ω ──(−)──────────────── [1/(1+T_g·s)] ──── P_m
         +  P_ref
```

**Transfer function** (from Δω to ΔP_m)
```
                   −(1/R)
G_gov(s) = ————————————————
               1 + T_g·s
```

**State equation**
```
T_g·ẋ = −x + P_ref − (1/R)·ω
P_m   = x
```

**Parameters**
- `R`      : Speed droop [pu/pu]  (default 0.05 = 5 %)
              Typical range: 0.04–0.06
- `T_g`    : Governor time constant [s]  (default 0.2)
- `P_ref`  : Power reference (setpoint) [pu]  (default 1.0)
- `omega`  : Speed deviation input [pu, constant parameter]  (default 0.0)

**States**
- `x(t)` : Governor valve/gate state (= P_m)

**Observed / output**
- `P_m(t)` : Mechanical power output [pu]

**Steady state** With ω=0: x_ss = P_ref, P_m = P_ref.
With ω≠0 at steady state: x_ss = P_ref − ω/R.

**Initialization** For a connected swing equation at equilibrium (ω=0):
set IC `x => P_ref`.

**Limitation** No saturation limits (P_min/P_max) in this version.
Full IEEEG1 with limits → M7. Use `clamp(P_m, P_min, P_max)` manually if needed.
"""
@mtkmodel DroopGovernor begin
    @parameters begin
        R     = 0.05, [description = "Speed droop [pu/pu], e.g. 0.05 = 5%"]
        T_g   = 0.2,  [description = "Governor time constant [s]"]
        P_ref = 1.0,  [description = "Power reference setpoint [pu]"]
        omega = 0.0,  [description = "Speed deviation input [pu] (constant parameter)"]
    end
    @variables begin
        x(t)   = 1.0, [description = "Governor state (valve/gate position)"]
        P_m(t),        [description = "Mechanical power output [pu] (algebraic observed — no IC)"]
    end
    @equations begin
        T_g * D(x) ~ -x + P_ref - (1 / R) * omega
        P_m        ~ x
    end
end


# ------------------------------------------------------------------ #
#  IEEEG1Governor  — simplified two-state version                     #
# ------------------------------------------------------------------ #
"""
    IEEEG1Governor

Simplified IEEEG1 speed governor: two-state lead-lag + droop.

**Block diagram** (simplified, no power limits)
```
           K · (1 + T2·s)
ω ─(1/R)──────────────────── [1/(1+T3·s)] ──── P_m
          (1 + T1·s)
```

The full IEEEG1 includes gate limits, valve stem limits, and turbine
nonlinearities (see Milestone M7).  This simplified version implements
the transfer function:

**Transfer function** (ω → P_m, with P_ref = const)
```
                −K·(1 + T2·s)
G(s) = ————————————————————————————
          R·(1 + T1·s)·(1 + T3·s)
```

**State equations**  (x₁ = lead-lag state, x₂ = servo state)
```
T1·ẋ₁ = −x₁ + (P_ref − (1/R)·ω)        [speed reference through droop]
T3·ẋ₂ = −x₂ + K·(x₁ + (T2/T1)·(P_ref − ω/R − x₁))   [lead-lag + servo]
P_m   = x₂
```

**Note** The above is a simplified realization.  The exact IEEEG1
realization (with additional states for T4, T5, T6, T7) is deferred to M7.

**Parameters**
- `K`      : Governor gain [-]  (default 20.0)
- `T1`     : Pilot valve time constant [s]  (default 0.1)
- `T2`     : Lead compensation time constant [s]  (default 0.0; often zero)
- `T3`     : Servo motor time constant [s]  (default 0.3)
- `R`      : Speed droop [pu/pu]  (default 0.05)
- `P_ref`  : Power reference [pu]  (default 1.0)
- `omega`  : Speed deviation [pu] (constant parameter)  (default 0.0)

**States**
- `x1(t)` : Pilot valve state
- `x2(t)` : Servo motor state (= P_m)

**Initialization**
At ω=0, steady state: x1_ss = P_ref, x2_ss = P_ref.
IC: `x1 => P_ref, x2 => P_ref`.
"""
@mtkmodel IEEEG1Governor begin
    @parameters begin
        K     = 20.0, [description = "Governor gain [-]"]
        T1    = 0.1,  [description = "Pilot valve time constant [s]"]
        T2    = 0.0,  [description = "Lead compensation time constant [s]"]
        T3    = 0.3,  [description = "Servo time constant [s]"]
        R     = 0.05, [description = "Speed droop [pu/pu]"]
        P_ref = 1.0,  [description = "Power reference [pu]"]
        omega = 0.0,  [description = "Speed deviation input [pu]"]
    end
    @variables begin
        x1(t)      = 1.0, [description = "Pilot valve state"]
        x2(t)      = 1.0, [description = "Servo state"]
        err(t),            [description = "Droop-corrected error signal [pu] (algebraic)"]
        lead_out(t),       [description = "Lead-lag output [pu] (algebraic)"]
        P_m(t),            [description = "Mechanical power output [pu] (algebraic)"]
    end
    @equations begin
        # Droop-corrected reference (algebraic)
        err         ~ P_ref - (1 / R) * omega
        # Pilot valve first-order lag: T1 * ẋ₁ = -x₁ + err
        T1 * D(x1)  ~ -x1 + err
        # Lead-lag output: y = (1 - T2/T1)·x₁ + (T2/T1)·err
        # When T2 = 0 this reduces to y = x₁  (pure lag)
        lead_out    ~ (1 - T2 / T1) * x1 + (T2 / T1) * err
        # Servo motor: T3 * ẋ₂ = -x₂ + K · lead_out
        T3 * D(x2)  ~ -x2 + K * lead_out
        P_m         ~ x2
    end
end
