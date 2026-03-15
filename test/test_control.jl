using Test
using PowerSystemMultiphysics

# ============================================================
# Tests for src/control/ — linearization, operating points, AP wrappers.
# ============================================================

@testset "OperatingPoint struct" begin
    op = PowerSystemMultiphysics.OperatingPoint(
        [1.0, 0.0],   # x0
        [1.0],        # u0
        [5.0, 0.1],   # p0
        1e-10,        # residual_norm
        true          # is_valid
    )
    @test op.is_valid == true
    @test length(op.x0) == 2
    @test op.residual_norm < 1e-8
end

@testset "Linearization stubs (M8 stub)" begin
    # TODO (M8): Test linearize_system returns (A,B,C,D) matrices.
    @test true
end

@testset "AnalysisPoint stubs (M8 stub)" begin
    # TODO (M8): Test insert_governor_ap returns modified system.
    @test true
end

@testset "Operating point search (M8 stub)" begin
    # TODO (M8): Test find_operating_point converges for a simple linear system.
    @test true
end
