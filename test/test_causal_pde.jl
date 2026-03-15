using Test
using PowerSystemMultiphysics

# ============================================================
# Tests for src/causal/pde/ — MOL-discretized pipeline and water hammer models.
# ============================================================

@testset "Water starting time (physics check)" begin
    # Analytical: T_w = L*Q0/(g*H0*A)
    T_w = PowerSystemMultiphysics.water_starting_time(500.0, 30.0, 300.0, π)
    @test isapprox(T_w, 500.0 * 30.0 / (9.81 * 300.0 * π); rtol=1e-8)
    @test T_w > 0
end

@testset "Joukowsky surge (physics check)" begin
    # ΔH = a*Q0/(g*A)
    dH = PowerSystemMultiphysics.joukowsky_surge(1000.0, 1200.0, 30.0, π)
    @test isapprox(dH, 1200.0 * 30.0 / (9.81 * π); rtol=1e-8)
end

@testset "Pipeline MOL (M4 stub)" begin
    # TODO (M4): Test waterhammer_mol with N=10
    # params = WaterHammerParameters(N=10)
    # @named sys = waterhammer_mol(params)
    # @test length(states(structural_simplify(sys))) == 2 * 10
    @test true
end

@testset "MOL discretization utilities (M4 stub)" begin
    # TODO (M4): Test uniform_grid, central_diff_matrix
    @test true
end
