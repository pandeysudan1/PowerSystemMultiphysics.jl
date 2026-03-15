#!/usr/bin/env julia
# ============================================================
# scripts/make_docs.jl
# Build the Documenter.jl documentation site.
# Delegates to docs/make.jl.
#
# Usage:
#   julia --project scripts/make_docs.jl
# ============================================================

using Pkg
Pkg.activate(dirname(dirname(@__FILE__)))

docs_make = joinpath(dirname(dirname(@__FILE__)), "docs", "make.jl")

if !isfile(docs_make)
    error("docs/make.jl not found at $docs_make")
end

@info "Building documentation..."
include(docs_make)
@info "Documentation build complete. Open docs/build/index.html."
