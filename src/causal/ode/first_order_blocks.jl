# ============================================================
# file: src/causal/ode/first_order_blocks.jl
# purpose: Standard first-order causal transfer-function blocks for
#          power-system control and governor modelling.
#
# Physical context
# ----------------
# These are the canonical building blocks of IEEE governor and AVR models
# (IEEEG1, GGOV1, PSS2B, etc.).  Every block is a single-state ODE whose
# transfer function is documented alongside the state equations so the two
# representations can be compared side-by-side.
#
# Modeling philosophy (Path A — causal)
# ----------------------------------------
# The input signal u_in is treated as a *parameter* so that each model is
# self-contained and can be solved with ODEProblem without connecting it to
# another system.  For time-varying inputs use ODE callbacks (see example 01).
# When these blocks are assembled into a larger causal model the user replaces
# the u_in parameter assignment with an algebraic equation that wires the
# output of one block to the input of the next.
#
# All models are defined with ModelingToolkit @mtkmodel (MTK 9 preferred API).
#
# Exported symbols
# ----------------
#   FirstOrderLag    — low-pass / lag filter          G(s) = K/(1+Ts)
#   LeadLag          — lead-lag compensator           G(s) = K(1+T1 s)/(1+T2 s)
#   WashoutFilter    — high-pass / washout filter     G(s) = K T_w s/(1+T_w s)
#
# Reference: Kundur (1994) §11.1; Anderson & Fouad (2003) App. B
# ============================================================

using ModelingToolkit

# ------------------------------------------------------------------ #
#  FirstOrderLag                                                       #
# ------------------------------------------------------------------ #
"""
    FirstOrderLag

First-order lag (low-pass) filter.

**Transfer function**
```
        K
G(s) = ———
       1+Ts
```

**State equation**
```
T ẋ = -x + K u_in
y  =  x
```

**Parameters**
- `K`    : DC gain  [-]  (default 1.0)
- `T`    : Time constant [s], must be > 0  (default 1.0)
- `u_in` : Input signal treated as a constant parameter  (default 0.0)

**States**
- `x(t)` : Filter state (equals the output y for K=1)

**Observed / output**
- `y(t)` : Output signal = x(t)

**Step response** (initial condition x₀ = 0, step u_in = U):
```
x(t) = K·U·(1 − exp(−t/T))
```

**Initialization** Set `x => 0.0` (or `x => K * u_in` for a pre-loaded IC).

**Research gap note** G3: When this block is embedded in a governor loop the
initial state must satisfy x₀ = K·u_in (steady-state).  No standard
automated strategy exists in MTK 9 for propagating this constraint across
a chain of blocks → addressed in `src/core/initialization.jl`.
"""
@mtkmodel FirstOrderLag begin
    @parameters begin
        K   = 1.0, [description = "DC gain [-]"]
        T   = 1.0, [description = "Time constant [s], T > 0"]
        u_in = 0.0, [description = "Input signal (constant parameter for standalone use)"]
    end
    @variables begin
        x(t) = 0.0, [description = "Filter state"]
        y(t),        [description = "Output signal y = x (algebraic observed — no IC)"]
    end
    @equations begin
        T * D(x) ~ -x + K * u_in
        y        ~ x
    end
end


# ------------------------------------------------------------------ #
#  LeadLag                                                            #
# ------------------------------------------------------------------ #
"""
    LeadLag

Lead-lag compensator (phase-advance / phase-retard filter).

**Transfer function**
```
       1 + T1·s
G(s) = K·————————
       1 + T2·s
```

**State equations** (T2 > 0 required)

Introduce state x as the output of the lag filter 1/(1+T2 s):
```
T2·ẋ = -x + u_in
y    =  K·[x + (T1/T2)·(u_in − x)]
     =  K·[(1 − T1/T2)·x  +  (T1/T2)·u_in]
```

**Special cases**
- T1 = 0         → pure lag      K/(1+T2 s)  (equivalent to FirstOrderLag)
- T1 = T2        → pure gain     K  (state evolves but output = K·u_in)
- T2 → 0         → pure lead     K(1+T1 s) — NOT representable as a 1-state ODE;
                                  use T2 ≥ 0.001 in practice.

**Parameters**
- `K`    : DC gain [-]
- `T1`   : Lead time constant [s]
- `T2`   : Lag time constant [s], must be > 0
- `u_in` : Input signal (constant parameter)

**States**
- `x(t)` : Internal lag state

**Observed / output**
- `y(t)` : Lead-lag output
"""
@mtkmodel LeadLag begin
    @parameters begin
        K    = 1.0, [description = "DC gain [-]"]
        T1   = 0.5, [description = "Lead time constant [s]"]
        T2   = 1.0, [description = "Lag time constant [s], T2 > 0"]
        u_in = 0.0, [description = "Input signal (constant parameter)"]
    end
    @variables begin
        x(t) = 0.0, [description = "Internal lag state"]
        y(t),        [description = "Lead-lag output (algebraic observed — no IC)"]
    end
    @equations begin
        T2 * D(x) ~ -x + u_in
        y         ~ K * ((1 - T1 / T2) * x + (T1 / T2) * u_in)
    end
end


# ------------------------------------------------------------------ #
#  WashoutFilter                                                       #
# ------------------------------------------------------------------ #
"""
    WashoutFilter

Washout (high-pass) filter.  Used in PSS and governor models to pass
transient deviations while rejecting steady-state signals.

**Transfer function**
```
       K·T_w·s
G(s) = ————————
       1 + T_w·s
```

**State equations**
```
T_w·ẋ = -x + u_in
y     =  K·(u_in − x)
```

**DC gain** = 0  (steady-state output is always zero regardless of u_in).
**High-frequency gain** = K.

**Typical use** Frequency deviation ω → PSS stabilizing signal.

**Parameters**
- `K`    : High-frequency gain [-]
- `T_w`  : Washout time constant [s], must be > 0
- `u_in` : Input signal (constant parameter)

**States**
- `x(t)` : Internal state

**Observed / output**
- `y(t)` : Filter output (→ 0 at steady state for any constant u_in)
"""
@mtkmodel WashoutFilter begin
    @parameters begin
        K    = 1.0, [description = "High-frequency gain [-]"]
        T_w  = 5.0, [description = "Washout time constant [s], T_w > 0"]
        u_in = 0.0, [description = "Input signal (constant parameter)"]
    end
    @variables begin
        x(t) = 0.0, [description = "Internal state"]
        y(t),        [description = "Filter output (algebraic observed — no IC)"]
    end
    @equations begin
        T_w * D(x) ~ -x + u_in
        y          ~ K * (u_in - x)
    end
end
