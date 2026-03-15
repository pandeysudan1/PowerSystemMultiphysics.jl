# ============================================================
# file: src/core/types.jl
# purpose: Abstract type hierarchy for PowerSystemMultiphysics.jl.
#          All component types derive from these abstract bases.
# milestone: M1
# ============================================================

"""
    AbstractPowerSystemComponent

Root abstract type for all components in PowerSystemMultiphysics.jl.
Every component — whether causal or acausal, ODE or DAE or PDE — is a subtype
of this type, enabling generic dispatch on component utilities.
"""
abstract type AbstractPowerSystemComponent end

"""
    AbstractCausalComponent <: AbstractPowerSystemComponent

Abstract type for causal (signal-flow) components.
Causal components have explicitly defined inputs and outputs and are
typically implemented as `ODESystem` or `DAESystem` objects.
"""
abstract type AbstractCausalComponent <: AbstractPowerSystemComponent end

"""
    AbstractAcausalComponent <: AbstractPowerSystemComponent

Abstract type for acausal (port-based / energy-domain) components.
Acausal components expose physical connector ports and are implemented
using the MTK `@mtkmodel` macro.
"""
abstract type AbstractAcausalComponent <: AbstractPowerSystemComponent end

# --- Domain subtypes ---

"""
    AbstractElectricalComponent <: AbstractPowerSystemComponent

Abstract type for components whose primary domain is electrical.
"""
abstract type AbstractElectricalComponent <: AbstractPowerSystemComponent end

"""
    AbstractMechanicalComponent <: AbstractPowerSystemComponent

Abstract type for components whose primary domain is mechanical (rotational).
"""
abstract type AbstractMechanicalComponent <: AbstractPowerSystemComponent end

"""
    AbstractHydraulicComponent <: AbstractPowerSystemComponent

Abstract type for components whose primary domain is hydraulic.
"""
abstract type AbstractHydraulicComponent <: AbstractPowerSystemComponent end

"""
    AbstractControlComponent <: AbstractPowerSystemComponent

Abstract type for control-oriented components (governors, AVRs, PSS, etc.).
"""
abstract type AbstractControlComponent <: AbstractPowerSystemComponent end

"""
    AbstractAssembly <: AbstractPowerSystemComponent

Abstract type for pre-assembled multi-component systems (e.g., a full hydro plant).
"""
abstract type AbstractAssembly <: AbstractPowerSystemComponent end

# --- Mathematical type markers ---

"""
    AbstractODEComponent <: AbstractCausalComponent

Marker type for components whose mathematical formulation is a plain ODE (no algebraic constraints).
"""
abstract type AbstractODEComponent <: AbstractCausalComponent end

"""
    AbstractDAEComponent <: AbstractCausalComponent

Marker type for components whose mathematical formulation is a DAE (includes algebraic equations).
"""
abstract type AbstractDAEComponent <: AbstractCausalComponent end

"""
    AbstractPDEComponent <: AbstractCausalComponent

Marker type for components whose mathematical formulation involves PDEs
(typically discretized via MOL or MOC before simulation).
"""
abstract type AbstractPDEComponent <: AbstractCausalComponent end

"""
    AbstractHybridComponent <: AbstractCausalComponent

Marker type for components with both continuous dynamics and discrete events (mode switching).
"""
abstract type AbstractHybridComponent <: AbstractCausalComponent end
