# ============================================================
# file: src/acausal/components/reservoir.jl
# purpose: Acausal hydraulic boundary components.
# milestone: M5
#
# Components
# ----------
#   Reservoir   — constant-head upstream boundary (large reservoir)
#   Tailwater   — constant-head downstream boundary (draft tube exit)
#
# Physical basis
# --------------
# A large reservoir maintains a fixed piezometric head regardless of
# outflow because its surface area is much larger than the pipe.
# This is the standard upstream boundary condition for hydropower
# transient analysis (IEC 60193, IEEE 1207-2011 §4).
#
# Equation:
#   port.H = H_res   (constant head)
#
# The port.Q is free (determined by the downstream system).
# Sign convention: Q > 0 means water flows OUT of the reservoir INTO
# the pipe (i.e., out of the reservoir's perspective = positive flow
# leaving the component, which in the connector convention means
# negative Q at the port since positive Q = into component).
# ============================================================

"""
    Reservoir

Constant-head upstream hydraulic boundary component.

Models a large reservoir whose water surface elevation stays constant.
The reservoir imposes the piezometric head `H_res` at its port.
The outflow is determined by the connected hydraulic network.

**Parameters**
- `H_res` : Water surface elevation / piezometric head [m]  (default 300.0)

**Port**
- `port :: HydraulicPort` — hydraulic connection to the penstock inlet.

**Equation**
```
port.H = H_res   (Dirichlet head boundary)
```

**Typical use** Connect `reservoir.port` to `pipe.port_a` (upstream).

**Research gap** G3: When the reservoir has finite volume or tidal variations,
H_res becomes a slow dynamic variable.  This constant-head model is valid for
reservoirs with storage capacity ≫ T_w · Q₀ (water starting time × rated flow).
"""
@mtkmodel Reservoir begin
    @parameters begin
        H_res = 300.0, [description = "Reservoir head (water surface elevation) [m]"]
    end
    @components begin
        port = HydraulicPort()
    end
    @equations begin
        port.H ~ H_res
    end
end


"""
    Tailwater

Constant-head downstream hydraulic boundary component.

Identical structure to `Reservoir` but represents the tailwater level at
the draft-tube exit (typically much lower than the upstream reservoir).

**Parameters**
- `H_tail` : Tailwater elevation [m]  (default 10.0)

**Port**
- `port :: HydraulicPort`

**Equation**
```
port.H = H_tail
```

**Typical use** Connect `pipe.port_b` to `tailwater.port` (downstream).
"""
@mtkmodel Tailwater begin
    @parameters begin
        H_tail = 10.0, [description = "Tailwater elevation [m]"]
    end
    @components begin
        port = HydraulicPort()
    end
    @equations begin
        port.H ~ H_tail
    end
end
