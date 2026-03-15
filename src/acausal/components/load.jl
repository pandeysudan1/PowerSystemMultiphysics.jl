# ============================================================
# file: src/acausal/components/load.jl
# purpose: Acausal load and electrical boundary components.
#   InfiniteBus      -- ideal voltage source (fixes Vmag, theta)
#   ConstantPQLoad   -- constant active and reactive power load
# milestone: M5
# ============================================================


# ------------------------------------------------------------------ #
#  InfiniteBus -- ideal voltage source                               #
# ------------------------------------------------------------------ #
"""
    InfiniteBus

Ideal infinite bus: fixes the voltage magnitude and angle at a `BusPin`,
absorbing or injecting any amount of active and reactive power.

Used as the network reference in SMIB (single-machine-infinite-bus) studies.

**Model equations**
```
terminal.Vmag  = Vmag_ref      (Dirichlet voltage magnitude)
terminal.theta = theta_ref     (Dirichlet voltage angle)
```
Active and reactive power injections (`terminal.P_inj`, `terminal.Q_inj`)
are free — determined by the connected generators and loads.

**Parameters**
- `Vmag_ref`  : Infinite bus voltage magnitude [pu]  (default 1.0)
- `theta_ref` : Infinite bus voltage angle [rad]  (default 0.0)

**Port**
- `terminal :: BusPin`
"""
@mtkmodel InfiniteBus begin
    @parameters begin
        Vmag_ref  = 1.0, [description = "Infinite bus voltage magnitude [pu]"]
        theta_ref = 0.0, [description = "Infinite bus voltage angle [rad]"]
    end
    @components begin
        terminal = BusPin()
    end
    @equations begin
        terminal.Vmag  ~ Vmag_ref
        terminal.theta ~ theta_ref
    end
end


# ------------------------------------------------------------------ #
#  ConstantPQLoad -- constant power load                             #
# ------------------------------------------------------------------ #
"""
    ConstantPQLoad

Constant active and reactive power load.

Injects negative power (consumes) at a `BusPin` terminal.

**Parameters**
- `P0` : Active power consumption [pu]  (default 1.0)
- `Q0` : Reactive power consumption [pu]  (default 0.3)

**Port**
- `terminal :: BusPin`
"""
@mtkmodel ConstantPQLoad begin
    @parameters begin
        P0 = 1.0, [description = "Active power consumption [pu]"]
        Q0 = 0.3, [description = "Reactive power consumption [pu]"]
    end
    @components begin
        terminal = BusPin()
    end
    @equations begin
        terminal.P_inj ~ -P0    # load consumes power (negative injection)
        terminal.Q_inj ~ -Q0
    end
end
