#!/usr/bin/env julia
# ============================================================
# scripts/bootstrap.jl
# Instantiate and precompile the PowerSystemMultiphysics package
# and all its dependencies. Run this once after cloning the repo.
#
# Usage:
#   julia --project scripts/bootstrap.jl
# ============================================================

using Pkg

@info "Activating project at $(dirname(dirname(@__FILE__)))"
Pkg.activate(dirname(dirname(@__FILE__)))

@info "Instantiating dependencies..."
Pkg.instantiate()

@info "Precompiling PowerSystemMultiphysics..."
Pkg.precompile()

@info "Bootstrap complete. Run tests with:"
println("  julia --project -e \"using Pkg; Pkg.test()\"")
println("Or run an example with:")
println("  julia --project examples/01_first_order_ode.jl")
