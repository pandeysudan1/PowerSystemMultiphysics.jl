module ControlSystemsExt

# ============================================================
# Extension: ControlSystemsExt
# Activated when ControlSystems.jl is loaded alongside PowerSystemMultiphysics.
# Provides Bode plots, Nyquist plots, step responses, and controller
# design functions using ControlSystems.jl types.
# milestone: M8
# ============================================================

using PowerSystemMultiphysics
using ControlSystems

# TODO (M8): Implement the following extension methods:
#
# PowerSystemMultiphysics.bode_plot(lsys::StateSpace; freq_range, kwargs...)
#   → bodeplot(lsys, freq_range; kwargs...)
#
# PowerSystemMultiphysics.nyquist_plot(lsys::StateSpace; kwargs...)
#   → nyquistplot(lsys; kwargs...)
#
# PowerSystemMultiphysics.step_response(lsys::StateSpace; tspan, kwargs...)
#   → step(lsys, tspan[2]; kwargs...)
#
# PowerSystemMultiphysics.gain_phase_margins(lsys::StateSpace)
#   → margin(lsys)

@info "ControlSystemsExt loaded (stub — M8 TODO)"

end # module ControlSystemsExt
