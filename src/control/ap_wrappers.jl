# ============================================================
# file: src/control/ap_wrappers.jl
# purpose: High-level wrappers for AnalysisPoint insertion and
#          loop-transfer function extraction. Provides domain-specific
#          helpers for common power system control loops.
# milestone: M8
# ============================================================

using ModelingToolkit


"""
    insert_governor_ap(sys; name=:governor_loop)
        -> (sys, ap_name::Symbol)

Insert an `AnalysisPoint` at the governor gate-output → turbine-gate-input
signal path in an assembled hydro plant or SMIB system.

In a `smib_hydro_system` or `hydro_plant_system`, the governor gate output
connects `governor.gate_out.u` to `turbine.gate_in.u`.  The analysis point
is inserted in series at this signal path, allowing the governor loop
transfer function `L_gov(s)` to be extracted via `linearize`.

# Arguments
- `sys`  : MTK `ODESystem` containing governor and turbine sub-systems.
- `name` : Symbol name for the analysis point  (default `:governor_loop`).

# Returns
`(sys, ap_name)` — the (potentially modified) system and analysis-point name.
"""
function insert_governor_ap(sys; name::Symbol = :governor_loop)
    return add_analysis_point!(sys, :governor_gate; name = name)
end


"""
    insert_avr_ap(sys; name=:avr_loop)
        -> (sys, ap_name::Symbol)

Insert an `AnalysisPoint` at the AVR output (field voltage `Efd`) signal
path in a generator + exciter system.

The analysis point enables extraction of the AVR open-loop transfer function
`L_avr(s) = G_avr(s) · G_gen(s)` when the excitation loop is broken.

# Arguments
- `sys`  : MTK `ODESystem` with an AVR / exciter component.
- `name` : Symbol name  (default `:avr_loop`).

# Returns
`(sys, ap_name)`.
"""
function insert_avr_ap(sys; name::Symbol = :avr_loop)
    return add_analysis_point!(sys, :avr_output; name = name)
end


"""
    get_loop_transfer_function(sys, ap_name; x0, p0, freq_range, kwargs...)
        -> NamedTuple(omega, gain_dB, phase_deg) or nothing

Extract the open-loop frequency response `L(jω)` at the analysis point
`ap_name` by linearizing and computing the frequency sweep.

# Arguments
- `sys`        : MTK `ODESystem` with an `AnalysisPoint` already inserted.
- `ap_name`    : Symbol returned by `insert_governor_ap` / `insert_avr_ap`.
- `x0`         : Operating-point state dict.
- `p0`         : Operating-point parameter dict.
- `freq_range` : Vector of angular frequencies [rad/s] for the Bode plot.

# Returns
`NamedTuple(omega, gain_dB, phase_deg)` (Bode data), or `nothing` on failure.
"""
function get_loop_transfer_function(
    sys,
    ap_name;
    x0         = Dict(),
    p0         = Dict(),
    freq_range = exp10.(range(-2, 2; length = 200)),
    kwargs...,
)
    ssys = structural_simplify(sys)

    # Locate symbolic variables corresponding to the analysis point
    # by searching for sub-systems named ap_name
    ap_input  = nothing
    ap_output = nothing
    try
        for sub in ModelingToolkit.get_systems(ssys)
            if nameof(sub) == ap_name
                ap_input  = ModelingToolkit.get_variable(sub, :u)
                ap_output = ModelingToolkit.get_variable(sub, :y)
                break
            end
        end
    catch
    end

    if isnothing(ap_input) || isnothing(ap_output)
        @warn "get_loop_transfer_function: AnalysisPoint :$ap_name not found in system."
        return nothing
    end

    return frequency_sweep(ssys, x0, p0;
        freq_range = freq_range,
        input_var  = ap_input,
        output_var = ap_output,
        kwargs...,
    )
end
