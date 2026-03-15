using Test
using PowerSystemMultiphysics

# ============================================================
# Tests for src/core/ — types, parameters, utilities, versioning
# ============================================================

@testset "Type hierarchy" begin
    # Verify abstract types are defined and subtypeable
    @test PowerSystemMultiphysics.AbstractPowerSystemComponent isa DataType
    @test PowerSystemMultiphysics.AbstractCausalComponent <: PowerSystemMultiphysics.AbstractPowerSystemComponent
    @test PowerSystemMultiphysics.AbstractAcausalComponent <: PowerSystemMultiphysics.AbstractPowerSystemComponent
end

@testset "Parameter structs" begin
    # SwingParameters defaults
    p = PowerSystemMultiphysics.SwingParameters()
    @test p.H == 5.0
    @test p.D == 0.1
    @test p.omega_0 ≈ 2π * 50.0

    # Keyword override
    p2 = PowerSystemMultiphysics.SwingParameters(H=8.0)
    @test p2.H == 8.0
    @test p2.D == 0.1  # unchanged default

    # HydroTurbineParameters
    pt = PowerSystemMultiphysics.HydroTurbineParameters()
    @test pt.At == 1.1
    @test pt.T_w == 1.0
end

@testset "Utility functions" begin
    # water_starting_time
    T_w = PowerSystemMultiphysics.water_starting_time(500.0, 30.0, 300.0, 3.14)
    @test T_w > 0
    @test isapprox(T_w, 500.0 * 30.0 / (9.81 * 300.0 * 3.14); rtol=1e-6)

    # joukowsky_surge
    dH = PowerSystemMultiphysics.joukowsky_surge(1000.0, 1200.0, 30.0, 3.14)
    @test dH > 0
    @test isapprox(dH, 1200.0 * 30.0 / (9.81 * 3.14); rtol=1e-6)

    # per_unit and from_per_unit
    @test PowerSystemMultiphysics.per_unit(100.0, 100.0) == 1.0
    @test PowerSystemMultiphysics.from_per_unit(1.0, 100.0) == 100.0
    @test PowerSystemMultiphysics.per_unit(50.0, 100.0) == 0.5

    # rmse
    a = [1.0, 2.0, 3.0]
    b = [1.0, 2.0, 3.0]
    @test PowerSystemMultiphysics.rmse(a, b) == 0.0

    a2 = [0.0]
    b2 = [1.0]
    @test PowerSystemMultiphysics.rmse(a2, b2) == 1.0

    # normalize_to_range
    @test PowerSystemMultiphysics.normalize_to_range(5.0, 0.0, 10.0) == 0.5
    @test PowerSystemMultiphysics.normalize_to_range(0.0, 0.0, 1.0) == 0.0
    @test PowerSystemMultiphysics.normalize_to_range(1.0, 0.0, 1.0) == 1.0
end

@testset "Versioning" begin
    info = PowerSystemMultiphysics.mtk_version_info()
    @test info.major isa Int
    @test info.major >= 9  # package requires MTK 9
end

@testset "Benchmark registry" begin
    # Registry starts empty
    @test PowerSystemMultiphysics.list_benchmarks() isa Vector{String}
    # get_benchmark on unknown ID raises ArgumentError
    @test_throws ArgumentError PowerSystemMultiphysics.get_benchmark("INVALID")
end
