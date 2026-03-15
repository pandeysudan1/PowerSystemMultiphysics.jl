# ============================================================
# file: src/acausal/connectors/signal.jl
# purpose: Causal signal connectors for control-physical interfaces.
# milestone: M5
#
# Role in acausal modeling
# -------------------------
# Physical connectors (HydraulicPort, RotationalPort, ElectricalPin) are
# acausal: causality is determined by the system topology.  Signal connectors
# are CAUSAL: the input receives a value, the output provides a value.
#
# Uses in this package:
#   - Governor gate position output → turbine gate input
#   - Generator speed measurement → governor speed input
#   - Setpoint references (P_ref, V_ref) → control components
#   - AnalysisPoint injection/extraction for loop-breaking (M8)
#
# Note on [input=true] / [output=true]
# These metadata annotations tell MTK that the variable must be driven
# externally (input) or is provided by the component (output).
# In causal connection: RealOutput.u must be connected to RealInput.u.
# ============================================================

"""
    RealInput

Causal connector receiving a scalar real-valued signal.

The signal `u` is marked as an input: it must be connected to a
`RealOutput` or driven by a source component.
"""
@connector RealInput begin
    u(t), [input = true, description = "Input signal value [-]"]
end


"""
    RealOutput

Causal connector providing a scalar real-valued signal.

The signal `u` is marked as an output: it must be computed by the
component and may be connected to one or more `RealInput` connectors.
"""
@connector RealOutput begin
    u(t), [output = true, description = "Output signal value [-]"]
end
