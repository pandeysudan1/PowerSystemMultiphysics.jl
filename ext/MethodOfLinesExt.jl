module MethodOfLinesExt

# ============================================================
# Extension: MethodOfLinesExt
# Activated when MethodOfLines.jl is loaded alongside PowerSystemMultiphysics.
# Provides alternative PDE discretization using MethodOfLines.jl's
# symbolic PDE system approach, as an alternative to the manual
# MOL discretization in src/causal/pde/.
# milestone: M4
# ============================================================

using PowerSystemMultiphysics
using MethodOfLines

# TODO (M4): Implement:
#
# PowerSystemMultiphysics.waterhammer_mol_mtkpde(params; name) -> ODESystem
#   Uses MethodOfLines.jl to symbolically discretize the water hammer PDE
#   defined as an MTK PDESystem, then converts to ODESystem.
#   This is the "official" MOL path; the manual discretization in
#   src/causal/pde/ is provided as a fallback/reference.

@info "MethodOfLinesExt loaded (stub — M4 TODO)"

end # module MethodOfLinesExt
