# ============================================================
# file: src/core/parameters.jl
# purpose: Parameter structs and default value sets for standard
#          power system components. Provides named, typed parameter
#          containers with documented physical units.
# milestone: M1
# ============================================================

"""
    ComponentParameters

Base struct for all parameter containers. Subtypes hold the
physical parameters for a specific component class.
"""
abstract type ComponentParameters end

"""
    SwingParameters

Parameters for the classical swing equation model.

# Fields
- `H::Float64`: Inertia constant [s].
- `D::Float64`: Damping coefficient [pu].
- `omega_0::Float64`: Synchronous speed [rad/s].
- `Pm::Float64`: Mechanical power input at operating point [pu].
"""
Base.@kwdef struct SwingParameters <: ComponentParameters
    H::Float64      = 5.0
    D::Float64      = 0.1
    omega_0::Float64 = 2π * 50.0
    Pm::Float64     = 1.0
end

"""
    HydroTurbineParameters

Parameters for the simplified nonlinear hydro turbine model (IEEE 1207-2011).

# Fields
- `At::Float64`: Turbine gain [pu].
- `D_turb::Float64`: Turbine self-damping [pu].
- `G_min::Float64`: Minimum gate opening [pu].
- `G_max::Float64`: Maximum gate opening [pu].
- `T_w::Float64`: Water starting time [s].
"""
Base.@kwdef struct HydroTurbineParameters <: ComponentParameters
    At::Float64     = 1.1
    D_turb::Float64 = 0.5
    G_min::Float64  = 0.0
    G_max::Float64  = 1.0
    T_w::Float64    = 1.0
end

"""
    GovernorIEEEG1Parameters

Parameters for the IEEEG1 speed governor model.

# Fields
- `T1::Float64`: Governor time constant [s].
- `T2::Float64`: Lead time constant [s].
- `T3::Float64`: Servo time constant [s].
- `K::Float64`: Governor gain [pu/pu].
- `Pmin::Float64`: Minimum power setpoint [pu].
- `Pmax::Float64`: Maximum power setpoint [pu].
"""
Base.@kwdef struct GovernorIEEEG1Parameters <: ComponentParameters
    T1::Float64   = 0.1
    T2::Float64   = 0.0
    T3::Float64   = 0.3
    K::Float64    = 20.0
    Pmin::Float64 = 0.0
    Pmax::Float64 = 1.05
end

"""
    PenstockParameters

Parameters for the penstock (hydraulic conduit) model.

# Fields
- `L::Float64`: Penstock length [m].
- `A::Float64`: Cross-sectional area [m²].
- `f::Float64`: Darcy-Weisbach friction factor [-].
- `D::Float64`: Pipe diameter [m].
- `H0::Float64`: Nominal head at turbine inlet [m].
- `Q0::Float64`: Nominal volumetric flow [m³/s].
"""
Base.@kwdef struct PenstockParameters <: ComponentParameters
    L::Float64   = 500.0
    A::Float64   = 3.14
    f::Float64   = 0.02
    D::Float64   = 2.0
    H0::Float64  = 300.0
    Q0::Float64  = 30.0
end

"""
    WaterHammerParameters

Parameters for the distributed water hammer PDE model.

# Fields
- `L::Float64`: Pipe length [m].
- `a::Float64`: Wave speed [m/s].
- `D::Float64`: Pipe diameter [m].
- `f::Float64`: Friction factor [-].
- `N::Int`: Number of spatial grid points for MOL discretization.
"""
Base.@kwdef struct WaterHammerParameters <: ComponentParameters
    L::Float64 = 500.0
    a::Float64 = 1200.0
    D::Float64 = 2.0
    f::Float64 = 0.02
    N::Int     = 20
end

"""
    GeneratorParameters

Parameters for the classical synchronous generator model.

# Fields
- `H::Float64`: Inertia constant [s].
- `D::Float64`: Damping coefficient [pu].
- `Xd::Float64`: d-axis synchronous reactance [pu].
- `Xdp::Float64`: d-axis transient reactance [pu].
- `Td0p::Float64`: d-axis open-circuit transient time constant [s].
- `Xq::Float64`: q-axis synchronous reactance [pu].
- `Ra::Float64`: Armature resistance [pu].
- `P_base::Float64`: Machine MVA base.
"""
Base.@kwdef struct GeneratorParameters <: ComponentParameters
    H::Float64     = 5.0
    D::Float64     = 0.1
    Xd::Float64    = 1.8
    Xdp::Float64   = 0.3
    Td0p::Float64  = 8.0
    Xq::Float64    = 1.7
    Ra::Float64    = 0.0
    P_base::Float64 = 100.0
end

"""
    ExciterParameters

Parameters for a first-order IEEE Type-1 exciter model.

# Fields
- `K_A::Float64`: Voltage regulator gain [pu/pu].
- `T_A::Float64`: Voltage regulator time constant [s].
- `K_E::Float64`: Exciter self-excitation constant.
- `T_E::Float64`: Exciter time constant [s].
- `K_F::Float64`: Rate feedback gain.
- `T_F::Float64`: Rate feedback time constant [s].
- `Efd_min::Float64`: Minimum field voltage [pu].
- `Efd_max::Float64`: Maximum field voltage [pu].
"""
Base.@kwdef struct ExciterParameters <: ComponentParameters
    K_A::Float64    = 400.0
    T_A::Float64    = 0.02
    K_E::Float64    = 1.0
    T_E::Float64    = 0.8
    K_F::Float64    = 0.03
    T_F::Float64    = 1.0
    Efd_min::Float64 = -6.0
    Efd_max::Float64 =  6.0
end

"""
    AVRParameters

Parameters for an automatic voltage regulator (AVR).

# Fields
- `K_pv::Float64`: Proportional gain for voltage error [pu/pu].
- `K_iv::Float64`: Integral gain for voltage error [pu/(pu·s)].
- `T_r::Float64`: Voltage measurement transducer time constant [s].
- `V_ref::Float64`: Voltage reference setpoint [pu].
- `Efd_min::Float64`: Minimum field voltage limit [pu].
- `Efd_max::Float64`: Maximum field voltage limit [pu].
"""
Base.@kwdef struct AVRParameters <: ComponentParameters
    K_pv::Float64   = 10.0
    K_iv::Float64   = 1.0
    T_r::Float64    = 0.02
    V_ref::Float64  = 1.0
    Efd_min::Float64 = -5.0
    Efd_max::Float64 =  5.0
end
