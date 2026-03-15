# ============================================================
# file: src/control/controller_templates.jl
# purpose: Template implementations of common power system controllers
#          as MTK @mtkmodel components with RealInput/RealOutput signal ports.
#          These can be connected to any acausal component system.
# milestone: M8
# ============================================================

using ModelingToolkit


# ------------------------------------------------------------------ #
#  PIDController  — proportional-integral-derivative with filter     #
# ------------------------------------------------------------------ #
"""
    PIDController

PID controller with a filtered derivative term.

Derivative approximation uses a first-order high-pass filter (time constant
`Tf`) to avoid amplifying high-frequency measurement noise:
```
u = Kp·e + Ki·∫e dt + Kd·(e − xd) / Tf
Tf·ẋd = e − xd
```

**States**: `xi(t)` (integral), `xd(t)` (derivative filter)
**Parameters**
- `Kp` : Proportional gain  (default 1.0)
- `Ki` : Integral gain  (default 0.1)
- `Kd` : Derivative gain  (default 0.0)
- `Tf` : Derivative filter time constant [s]  (default 0.01)

**Ports**
- `input  :: RealInput`  — error signal e(t)
- `output :: RealOutput` — control signal u(t)

**Note** Saturation / anti-windup are not implemented in this template.
"""
@mtkmodel PIDController begin
    @parameters begin
        Kp = 1.0,   [description = "Proportional gain [-]"]
        Ki = 0.1,   [description = "Integral gain [1/s]"]
        Kd = 0.0,   [description = "Derivative gain [s]"]
        Tf = 0.01,  [description = "Derivative filter time constant [s]"]
    end
    @components begin
        input  = RealInput()
        output = RealOutput()
    end
    @variables begin
        xi(t) = 0.0, [description = "Integral state [-]"]
        xd(t) = 0.0, [description = "Derivative filter state [-]"]
    end
    @equations begin
        D(xi)      ~ input.u
        Tf * D(xd) ~ input.u - xd
        output.u   ~ Kp * input.u + Ki * xi + Kd * (input.u - xd) / Tf
    end
end


# ------------------------------------------------------------------ #
#  LeadLagController  — first-order lead-lag compensator             #
# ------------------------------------------------------------------ #
"""
    LeadLagController

First-order lead-lag compensator with DC gain `K`.

Transfer function: `H(s) = K · (1 + T_lead·s) / (1 + T_lag·s)`

State-space realisation:
```
T_lag · ẋ = u − x
y = K·(T_lead/T_lag)·u + K·(1 − T_lead/T_lag)·x
```

**State**: `x(t)`
**Parameters**
- `K`      : DC gain  (default 1.0)
- `T_lead` : Lead time constant [s]  (default 0.1)
- `T_lag`  : Lag time constant [s]  (default 1.0)

**Ports**
- `input  :: RealInput`  — input signal
- `output :: RealOutput` — compensated output signal
"""
@mtkmodel LeadLagController begin
    @parameters begin
        K      = 1.0,  [description = "DC gain [-]"]
        T_lead = 0.1,  [description = "Lead time constant [s]"]
        T_lag  = 1.0,  [description = "Lag time constant [s]"]
    end
    @components begin
        input  = RealInput()
        output = RealOutput()
    end
    @variables begin
        x(t) = 0.0, [description = "First-order lag state [-]"]
    end
    @equations begin
        T_lag * D(x) ~ input.u - x
        output.u     ~ K * (T_lead / T_lag) * input.u +
                        K * (1 - T_lead / T_lag) * x
    end
end


# ------------------------------------------------------------------ #
#  DroopController  — frequency-droop active power controller        #
# ------------------------------------------------------------------ #
"""
    DroopController

Static frequency-droop active power controller (purely algebraic).

```
P_output = P_ref − (1/R) · Δf
```

**Parameters**
- `R`     : Droop coefficient [pu/pu]  (default 0.05)
- `P_ref` : Reference active power [pu]  (default 0.8)

**Ports**
- `input  :: RealInput`  — frequency deviation Δf [pu]
- `output :: RealOutput` — active power command P [pu]
"""
@mtkmodel DroopController begin
    @parameters begin
        R     = 0.05, [description = "Droop coefficient [pu/pu]"]
        P_ref = 0.8,  [description = "Reference active power [pu]"]
    end
    @components begin
        input  = RealInput()
        output = RealOutput()
    end
    @equations begin
        output.u ~ P_ref - (1 / R) * input.u
    end
end


# ------------------------------------------------------------------ #
#  DeadBand  — symmetric dead-band element                           #
# ------------------------------------------------------------------ #
"""
    DeadBand

Symmetric dead-band element (purely algebraic).

```
y =  u − db_width/2   if  u >  db_width/2
y =  u + db_width/2   if  u < −db_width/2
y =  0                otherwise
```

Implemented with nested `ifelse` for symbolic compatibility.

**Parameters**
- `db_width` : Total dead-band width  (default 0.02)

**Ports**
- `input  :: RealInput`  — input signal
- `output :: RealOutput` — dead-band output
"""
@mtkmodel DeadBand begin
    @parameters begin
        db_width = 0.02, [description = "Total dead-band width [-]"]
    end
    @components begin
        input  = RealInput()
        output = RealOutput()
    end
    @equations begin
        output.u ~ ifelse(
            input.u >  db_width / 2,
            input.u -  db_width / 2,
            ifelse(
                input.u < -db_width / 2,
                input.u +  db_width / 2,
                0.0,
            ),
        )
    end
end
