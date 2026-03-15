# ============================================================
# file: src/acausal/components/line.jl
# purpose: Acausal transmission line component using the static pi-model.
#          Two BusPin connectors with series R+jX impedance and
#          shunt B/2 capacitances at each end.
# milestone: M5
#
# Physical model
# --------------
# Static pi-model (Kundur 1994 §6.2.1):
#
#   Series admittance:   Gs = R/(R²+X²),  Bs = -X/(R²+X²)   (Bs < 0, inductive)
#   Shunt admittance:    jB/2 at each terminal               (B > 0, capacitive)
#
# Power flow equations (θ = θ_from − θ_to):
#   port_from.P_inj = −Vf²·Gs + Vf·Vt·(Gs·cos θ + Bs·sin θ)
#   port_from.Q_inj =  Vf²·(Bs+B/2) − Vf·Vt·(Bs·cos θ − Gs·sin θ)
#   port_to.P_inj   = −Vt²·Gs + Vt·Vf·(Gs·cos θ − Bs·sin θ)
#   port_to.Q_inj   =  Vt²·(Bs+B/2) − Vt·Vf·(Bs·cos θ + Gs·sin θ)
#
# Lossless check (R=0, Gs=0): from-to power sum = 0 ✓
#
# Reference: Kundur (1994) §6.2; Grainger & Stevenson (1994) §6.2
# ============================================================


"""
    TransmissionLine

Acausal static pi-model transmission line.

Couples two `BusPin` ports via series R+jX impedance and shunt capacitances
B/2 at each terminal (the π-model "wings").

**Power flow equations** (let θ = `port_from.theta − port_to.theta`,
Vf = `port_from.Vmag`, Vt = `port_to.Vmag`):
```
Gs =  R / (R² + X²)       [series conductance, ≥ 0]
Bs = −X / (R² + X²)       [series susceptance, ≤ 0 for inductive lines]

port_from.P_inj = −Vf²·Gs + Vf·Vt·(Gs·cos θ + Bs·sin θ)
port_from.Q_inj =  Vf²·(Bs + B/2) − Vf·Vt·(Bs·cos θ − Gs·sin θ)
port_to.P_inj   = −Vt²·Gs + Vt·Vf·(Gs·cos θ − Bs·sin θ)
port_to.Q_inj   =  Vt²·(Bs + B/2) − Vt·Vf·(Bs·cos θ + Gs·sin θ)
```

Lossless check: for R=0, `port_from.P_inj + port_to.P_inj = 0` ✓

**Parameters**
- `R`  : Series resistance [pu on system MVA base]  (default 0.01)
- `X`  : Series reactance [pu on system MVA base]  (default 0.1; X ≫ R typical)
- `B`  : Total shunt susceptance [pu]  (default 0.02; each terminal gets B/2)

**Ports**
- `port_from :: BusPin` — sending-end bus terminal
- `port_to   :: BusPin` — receiving-end bus terminal

**Initialization** Purely algebraic (no states).
At matched voltages (Vf=Vt=1, θ=0, R=0): P_inj = 0, Q_inj = B/2 per terminal.

**Limitation** Static model only (no electromagnetic transients).
"""
@mtkmodel TransmissionLine begin
    @parameters begin
        R = 0.01,  [description = "Series resistance [pu]"]
        X = 0.1,   [description = "Series reactance [pu]"]
        B = 0.02,  [description = "Total shunt susceptance [pu] (B/2 at each end)"]
    end
    @components begin
        port_from = BusPin()
        port_to   = BusPin()
    end
    @equations begin
        # From-end injection into connected bus
        # Gs = R/(R²+X²), Bs = -X/(R²+X²), θ = port_from.theta - port_to.theta
        port_from.P_inj ~ -port_from.Vmag^2 * R / (R^2 + X^2) +
                           port_from.Vmag * port_to.Vmag *
                           (R / (R^2 + X^2) * cos(port_from.theta - port_to.theta) +
                            (-X / (R^2 + X^2)) * sin(port_from.theta - port_to.theta))
        port_from.Q_inj ~ port_from.Vmag^2 * (-X / (R^2 + X^2) + B / 2) -
                           port_from.Vmag * port_to.Vmag *
                           ((-X / (R^2 + X^2)) * cos(port_from.theta - port_to.theta) -
                            R / (R^2 + X^2) * sin(port_from.theta - port_to.theta))

        # To-end injection into connected bus
        port_to.P_inj ~ -port_to.Vmag^2 * R / (R^2 + X^2) +
                         port_to.Vmag * port_from.Vmag *
                         (R / (R^2 + X^2) * cos(port_from.theta - port_to.theta) -
                          (-X / (R^2 + X^2)) * sin(port_from.theta - port_to.theta))
        port_to.Q_inj ~ port_to.Vmag^2 * (-X / (R^2 + X^2) + B / 2) -
                         port_to.Vmag * port_from.Vmag *
                         ((-X / (R^2 + X^2)) * cos(port_from.theta - port_to.theta) +
                          R / (R^2 + X^2) * sin(port_from.theta - port_to.theta))
    end
end
