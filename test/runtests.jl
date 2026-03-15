using Test
using PowerSystemMultiphysics

# ============================================================
# Main test runner for PowerSystemMultiphysics.jl
# Run with: julia --project -e "using Pkg; Pkg.test()"
# ============================================================

@testset "PowerSystemMultiphysics.jl" begin

    @testset "Core" begin
        include("test_core.jl")
    end

    @testset "Causal ODE" begin
        include("test_causal_ode.jl")
    end

    @testset "Causal DAE" begin
        include("test_causal_dae.jl")
    end

    @testset "Causal PDE" begin
        include("test_causal_pde.jl")
    end

    @testset "Acausal" begin
        include("test_acausal.jl")
    end

    @testset "Benchmarks" begin
        include("test_benchmarks.jl")
    end

    @testset "Control" begin
        include("test_control.jl")
    end

end
