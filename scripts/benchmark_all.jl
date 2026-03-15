#!/usr/bin/env julia
# ============================================================
# scripts/benchmark_all.jl
# Run the complete benchmark suite and save results to results/benchmarks/.
# Prints a summary table on completion.
#
# Usage:
#   julia --project scripts/benchmark_all.jl
#   julia --project scripts/benchmark_all.jl B1 B4  # run specific benchmarks
# ============================================================

using Pkg
Pkg.activate(dirname(dirname(@__FILE__)))

using PowerSystemMultiphysics

root = dirname(dirname(@__FILE__))
results_dir = joinpath(root, "results", "benchmarks")
mkpath(results_dir)

available = PowerSystemMultiphysics.list_benchmarks()
@info "Registered benchmarks: $(isempty(available) ? "none (M7 TODO)" : join(available, ", "))"

requested = isempty(ARGS) ? available : intersect(ARGS, available)

if isempty(requested)
    @warn "No benchmarks to run. Implement and register benchmarks in Milestone M7."
    exit(0)
end

results = Dict{String,Any}()
for id in requested
    @info "Running benchmark $id..."
    result = PowerSystemMultiphysics.run_benchmark(id)
    results[id] = result
    if !isnothing(result)
        PowerSystemMultiphysics.save_benchmark_results(id, result; output_dir=results_dir)
    end
end

println("\n=== Benchmark Summary ===")
println("$(lpad("ID",6)) | $(lpad("Pass",5)) | $(lpad("RMSE",12)) | Name")
println("-"^50)
for (id, r) in sort(collect(results))
    if isnothing(r)
        println("$(lpad(id,6)) | $(lpad("N/A",5)) | $(lpad("N/A",12)) | (not implemented)")
    else
        println("$(lpad(id,6)) | $(lpad(string(r.pass),5)) | $(lpad(string(round(r.rmse; digits=6)),12)) | $(r.name)")
    end
end
