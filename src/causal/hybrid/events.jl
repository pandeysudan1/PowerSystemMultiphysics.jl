# ============================================================
# file: src/causal/hybrid/events.jl
# purpose: Discrete event definitions for hybrid power system models.
#          Provides standardized event callbacks for: three-phase faults,
#          circuit breaker operations, load steps, and frequency relays.
# milestone: M4
# ============================================================


"""
    fault_event_times(t_on, t_off) -> (Float64, Float64)

Validate and return fault event times. Requires `t_on >= 0` and `t_off > t_on`.
"""
function fault_event_times(t_on::Real, t_off::Real)
    t_on  >= 0    || throw(ArgumentError("t_on must be non-negative, got $t_on"))
    t_off >  t_on || throw(ArgumentError("t_off must be greater than t_on"))
    return (Float64(t_on), Float64(t_off))
end


"""
    smib_fault_discrete_events(X_e_sym, X_fault, X_e_normal, t_on, t_off)
        -> Vector of discrete event pairs

Build timed discrete event pairs for a fault-on / fault-clear sequence on the
external reactance parameter `X_e_sym`.

Returns `[t_on => [X_e_sym ~ X_fault], t_off => [X_e_sym ~ X_e_normal]]`,
ready to pass as `discrete_events` to `ODESystem(...)`.

# Arguments
- `X_e_sym`   : MTK symbolic parameter for external reactance
- `X_fault`   : Fault impedance [pu] (near-zero for a bolted three-phase fault)
- `X_e_normal`: Pre-/post-fault external reactance [pu]
- `t_on`      : Fault application time [s]
- `t_off`     : Fault clearing time [s]
"""
function smib_fault_discrete_events(
    X_e_sym,
    X_fault   ::Real,
    X_e_normal::Real,
    t_on      ::Real,
    t_off     ::Real,
)
    ton, toff = fault_event_times(t_on, t_off)
    return [
        ton  => [X_e_sym ~ Float64(X_fault)],
        toff => [X_e_sym ~ Float64(X_e_normal)],
    ]
end


"""
    load_shed_discrete_events(P_sym, Q_sym, P_shed, Q_shed, t_shed)
        -> Vector of discrete event pairs

Build a single timed discrete event for load shedding at `t_shed`.

Returns `[t_shed => [P_sym ~ P_shed, Q_sym ~ Q_shed]]`.
"""
function load_shed_discrete_events(
    P_sym  ,
    Q_sym  ,
    P_shed ::Real,
    Q_shed ::Real,
    t_shed ::Real,
)
    t_shed >= 0 || throw(ArgumentError("t_shed must be non-negative, got $t_shed"))
    return [
        Float64(t_shed) => [P_sym ~ Float64(P_shed), Q_sym ~ Float64(Q_shed)],
    ]
end


"""
    breaker_open_event(X_line_sym, X_open, t_open) -> Vector of discrete event pairs

Return a single timed event that opens a circuit breaker by setting the line
reactance `X_line_sym` to `X_open` (large value) at `t_open` [s].
"""
function breaker_open_event(X_line_sym, X_open::Real, t_open::Real)
    t_open >= 0 || throw(ArgumentError("t_open must be non-negative, got $t_open"))
    return [Float64(t_open) => [X_line_sym ~ Float64(X_open)]]
end
