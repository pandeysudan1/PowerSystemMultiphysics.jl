# ============================================================
# file: src/causal/ode/second_order_blocks.jl
# purpose: Second-order causal ODE blocks.
#
# Physical context
# ----------------
# Second-order dynamics appear in:
#   - mechanical resonance (shaft torsion, turbine-generator two-mass)
#   - electrical resonance (LC circuits, sub-synchronous resonance)
#   - filtered measurement loops with two cascaded first-order lags
#   - actuator dynamics in hydraulic and pneumatic servos
#
# Exported symbols
# ----------------
#   SecondOrderOscillator  — PT2 / standard 2nd-order system
#   TwoPoleFilter          — two cascaded first-order lags (no resonance peak)
#
# Reference: Ogata (2010) §4.3; Kundur (1994) §15 (torsional dynamics)
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  SecondOrderOscillator  (PT2 element)                               #
# ------------------------------------------------------------------ #
"""
    SecondOrderOscillator

Standard second-order (PT2) dynamic element.

**Transfer function**
```
              K · ωₙ²
G(s) = ———————————————————————
       s² + 2·ζ·ωₙ·s + ωₙ²
```

**State equations**  (x₁ = position/output state, x₂ = velocity state)
```
ẋ₁ = x₂
ẋ₂ = ωₙ²·(K·u_in − x₁) − 2·ζ·ωₙ·x₂
y  = x₁
```

**Parameters**
- `K`     : DC gain [-]             (default 1.0)
- `omega_n`: Natural frequency [rad/s]  (default 1.0)
- `zeta`  : Damping ratio [-]       (default 0.7)
             ζ < 1 → underdamped (oscillatory step response)
             ζ = 1 → critically damped (no overshoot)
             ζ > 1 → overdamped (no oscillation)
- `u_in`  : Input signal (constant parameter)  (default 0.0)

**States**
- `x1(t)` : Output state (position / head / flux)
- `x2(t)` : Rate state (velocity / flow derivative)

**Observed / output**
- `y(t)`  : Output = x1

**Step response** (x₁₀ = x₂₀ = 0, step u_in = U):

  Underdamped (ζ < 1):
  ```
  x₁(t) = K·U·[1 − exp(−ζωₙt)·(cos(ωd·t) + (ζ/√(1−ζ²))·sin(ωd·t))]
  ```
  where ωd = ωₙ√(1−ζ²) is the damped natural frequency.

**Typical use in power systems**
- Two-mass shaft torsion model (K=1, ωₙ = shaft torsional mode freq.)
- Hydraulic servo actuator
- AVR second-order measurement filter
"""
@mtkmodel SecondOrderOscillator begin
    @parameters begin
        K       = 1.0, [description = "DC gain [-]"]
        omega_n = 1.0, [description = "Natural frequency [rad/s], ωₙ > 0"]
        zeta    = 0.7, [description = "Damping ratio [-], ζ > 0"]
        u_in    = 0.0, [description = "Input signal (constant parameter)"]
    end
    @variables begin
        x1(t) = 0.0, [description = "Output state (position-like)"]
        x2(t) = 0.0, [description = "Rate state (velocity-like)"]
        y(t),         [description = "Output signal y = x1 (algebraic observed — no IC)"]
    end
    @equations begin
        D(x1) ~ x2
        D(x2) ~ omega_n^2 * (K * u_in - x1) - 2 * zeta * omega_n * x2
        y     ~ x1
    end
end


# ------------------------------------------------------------------ #
#  TwoPoleFilter  (two cascaded FirstOrderLag elements)               #
# ------------------------------------------------------------------ #
"""
    TwoPoleFilter

Two cascaded first-order lag filters.  Unlike `SecondOrderOscillator`,
this filter cannot exhibit resonance; the step response is always monotone.

**Transfer function**
```
              K
G(s) = ————————————————
       (1+T1·s)(1+T2·s)
```

**State equations**
```
T1·ẋ₁ = -x₁ + K·u_in        (first lag drives x₁)
T2·ẋ₂ = -x₂ + x₁            (second lag drives x₂)
y     =  x₂
```

**Parameters**
- `K`    : Overall DC gain [-]
- `T1`   : First-stage time constant [s]
- `T2`   : Second-stage time constant [s]
- `u_in` : Input signal (constant parameter)

**States**
- `x1(t)` : Output of first lag stage
- `x2(t)` : Output of second lag stage (= system output)

**Typical use**
- Measurement transducer chain (voltage / frequency sensor)
- Governor valve actuator (two-stage servo)
"""
@mtkmodel TwoPoleFilter begin
    @parameters begin
        K    = 1.0, [description = "DC gain [-]"]
        T1   = 1.0, [description = "First-stage time constant [s]"]
        T2   = 0.5, [description = "Second-stage time constant [s]"]
        u_in = 0.0, [description = "Input signal (constant parameter)"]
    end
    @variables begin
        x1(t) = 0.0, [description = "First-stage state"]
        x2(t) = 0.0, [description = "Second-stage state (output)"]
        y(t),         [description = "Output signal y = x2 (algebraic observed — no IC)"]
    end
    @equations begin
        T1 * D(x1) ~ -x1 + K * u_in
        T2 * D(x2) ~ -x2 + x1
        y          ~ x2
    end
end
