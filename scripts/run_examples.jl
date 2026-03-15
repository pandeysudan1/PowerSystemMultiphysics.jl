#!/usr/bin/env julia
# ============================================================
# scripts/run_examples.jl
# Run all example scripts in examples/ and report pass/fail.
# Useful for smoke-testing that all examples are runnable.
#
# Usage:
#   julia --project scripts/run_examples.jl
#   julia --project scripts/run_examples.jl 01 07  # run specific examples
# ============================================================

using Pkg
Pkg.activate(dirname(dirname(@__FILE__)))

examples_dir = joinpath(dirname(dirname(@__FILE__)), "examples")
example_files = sort(filter(f -> endswith(f, ".jl"), readdir(examples_dir)))

# If specific examples requested via args (e.g., "01" "07"), filter
if !isempty(ARGS)
    example_files = filter(f -> any(startswith(f, a) for a in ARGS), example_files)
end

@info "Running $(length(example_files)) example(s) from $examples_dir"

results = Dict{String,Symbol}()

for fname in example_files
    fpath = joinpath(examples_dir, fname)
    @info "Running: $fname"
    try
        include(fpath)
        results[fname] = :pass
        @info "PASS: $fname"
    catch e
        results[fname] = :fail
        @error "FAIL: $fname" exception=e
    end
end

println("\n=== Example Run Summary ===")
for (f, status) in sort(collect(results))
    println("$(status == :pass ? "PASS" : "FAIL"): $f")
end

n_pass = count(v -> v == :pass, values(results))
n_fail = count(v -> v == :fail, values(results))
println("\n$n_pass passed, $n_fail failed.")

if n_fail > 0
    exit(1)
end
