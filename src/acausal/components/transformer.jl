# ============================================================
# file: src/acausal/components/transformer.jl
# purpose: Acausal two-winding power transformer.
#          Implements the standard off-nominal turns-ratio pi-model
#          connecting two BusPin ports.
# milestone: M5
#
# Physical model
# --------------
# Off-nominal turns-ratio pi-model (Kundur 1994 §6.2.2):
#
#   Series admittance:  y = Gt + jBt = 1 / (Rt + jXt)
#     Gt =  Rt / (Rt² + Xt²)
#     Bt = −Xt / (Rt² + Xt²)
#   Turns ratio:        n  (primary / secondary, pu)
#   Effective primary voltage: V1eff = primary.Vmag / n
#
# Power flow equations (θ = θ_primary − θ_secondary):
#   primary.P_inj   = −V1eff²·Gt + V1eff·V2·(Gt·cos θ + Bt·sin θ)
#   primary.Q_inj   =  V1eff²·Bt − V1eff·V2·(Bt·cos θ − Gt·sin θ)
#   secondary.P_inj = −V2²·Gt    + V2·V1eff·(Gt·cos θ − Bt·sin θ)
#   secondary.Q_inj =  V2²·Bt    − V2·V1eff·(Bt·cos θ + Gt·sin θ)
#
# Reference: Kundur (1994) §6.2; Grainger & Stevenson (1994) §2.6
# ============================================================


"""
    Transformer

Acausal two-winding power transformer with off-nominal turns ratio.

Implements the standard pi-equivalent model: series leakage impedance
(Rt + jXt) plus the ideal transformer with turns ratio n (primary/secondary).
Both `primary` and `secondary` are `BusPin` connectors.

**Power flow equations** (let θ = `primary.theta − secondary.theta`,
V1 = `primary.Vmag`, V2 = `secondary.Vmag`, V1eff = V1/n):
```
Gt  =  Rt / (Rt² + Xt²)         [series conductance]
Bt  = −Xt / (Rt² + Xt²)         [series susceptance]

primary.P_inj   = −(V1/n)²·Gt + (V1/n)·V2·(Gt·cos θ + Bt·sin θ)
primary.Q_inj   =  (V1/n)²·Bt − (V1/n)·V2·(Bt·cos θ − Gt·sin θ)
secondary.P_inj = −V2²·Gt      + V2·(V1/n)·(Gt·cos θ − Bt·sin θ)
secondary.Q_inj =  V2²·Bt      − V2·(V1/n)·(Bt·cos θ + Gt·sin θ)
```

Power balance: at zero losses (Rt=0), `primary.P_inj + secondary.P_inj = 0` ✓

**Parameters**
- `n`   : Off-nominal turns ratio (primary/secondary) [pu]  (default 1.0)
          n > 1 → secondary is lower voltage.
- `Rt`  : Winding resistance [pu on transformer MVA base]  (default 0.005)
- `Xt`  : Leakage reactance [pu on transformer MVA base]  (default 0.1)

**Ports**
- `primary   :: BusPin` — high-voltage or sending-end bus terminal
- `secondary :: BusPin` — low-voltage or receiving-end bus terminal

**Initialization** Purely algebraic (no states).

**Limitation** No magnetizing branch; no OLTC model (deferred to M6).
"""
@mtkmodel Transformer begin
    @parameters begin
        n  = 1.0,   [description = "Off-nominal turns ratio (primary/secondary) [pu]"]
        Rt = 0.005, [description = "Winding resistance [pu]"]
        Xt = 0.1,   [description = "Leakage reactance [pu]"]
    end
    @components begin
        primary   = BusPin()
        secondary = BusPin()
    end
    @equations begin
        # Primary-side power injection (into connected bus; negative = drawing power)
        # Gt = Rt/(Rt²+Xt²), Bt = -Xt/(Rt²+Xt²), V1eff = primary.Vmag/n, θ = primary.theta-secondary.theta
        primary.P_inj ~ -(primary.Vmag / n)^2 * Rt / (Rt^2 + Xt^2) +
                         (primary.Vmag / n) * secondary.Vmag *
                         (Rt / (Rt^2 + Xt^2) * cos(primary.theta - secondary.theta) +
                          (-Xt / (Rt^2 + Xt^2)) * sin(primary.theta - secondary.theta))
        primary.Q_inj ~  (primary.Vmag / n)^2 * (-Xt / (Rt^2 + Xt^2)) -
                         (primary.Vmag / n) * secondary.Vmag *
                         ((-Xt / (Rt^2 + Xt^2)) * cos(primary.theta - secondary.theta) -
                          Rt / (Rt^2 + Xt^2) * sin(primary.theta - secondary.theta))

        # Secondary-side power injection (into connected bus)
        secondary.P_inj ~ -secondary.Vmag^2 * Rt / (Rt^2 + Xt^2) +
                           secondary.Vmag * (primary.Vmag / n) *
                           (Rt / (Rt^2 + Xt^2) * cos(primary.theta - secondary.theta) -
                            (-Xt / (Rt^2 + Xt^2)) * sin(primary.theta - secondary.theta))
        secondary.Q_inj ~  secondary.Vmag^2 * (-Xt / (Rt^2 + Xt^2)) -
                           secondary.Vmag * (primary.Vmag / n) *
                           ((-Xt / (Rt^2 + Xt^2)) * cos(primary.theta - secondary.theta) +
                            Rt / (Rt^2 + Xt^2) * sin(primary.theta - secondary.theta))
    end
end
