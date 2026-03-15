# ============================================================
# file: src/benchmarks/benchmark_utils.jl
# purpose: Utility functions for running, comparing, and reporting
#          benchmark results. Includes trajectory comparison, summary
#          statistics, and plain-text result export.
# milestone: M7
# ============================================================

using Dates
using OrdinaryDiffEq
using SciMLBase


"""
    run_benchmark(id::String; solver=Rodas5P(), kwargs...)
        -> NamedTuple(id, sol, elapsed_time, pass, rmse_val)

Run the registered benchmark `id`, time it, and return a result named-tuple.

The builder function from the registry is called to produce an `ODEProblem`
which is then solved with `solver`.  The result is flagged as passing if the
solver returns `ReturnCode.Success`.

# Returns
`NamedTuple` with fields:
- `id`           : Benchmark ID string.
- `sol`          : SciML solution object (or `nothing` on failure).
- `elapsed_time` : Wall-clock time in seconds.
- `pass`         : `true` if the solver succeeded.
- `rmse_val`     : RMSE against analytical reference (or `NaN` if unavailable).
"""
function run_benchmark(id::String; solver = Rodas5P(), kwargs...)
    case = get_benchmark(id)

    t_start = time()
    sol     = nothing
    pass    = false

    try
        prob = case.builder()
        sol  = solve(prob, solver; reltol = 1e-6, abstol = 1e-8, kwargs...)
        pass = (sol.retcode == ReturnCode.Success)
    catch e
        @warn "run_benchmark($id): solver threw — $e"
    end

    elapsed = time() - t_start

    # Attempt RMSE against analytical reference (only for benchmarks that provide one)
    rmse_val = NaN
    try
        ref_fn = _get_reference_fn(id)
        if !isnothing(ref_fn) && !isnothing(sol)
            ref      = ref_fn()
            t_ref    = ref.t
            y_ref    = ref.delta   # default: compare rotor angle
            y_sol    = [sol(t)[1] for t in t_ref]
            rmse_val = rmse(y_ref, y_sol)
        end
    catch
    end

    result = (id = id, sol = sol, elapsed_time = elapsed, pass = pass, rmse_val = rmse_val)
    @info "Benchmark $id: pass=$(result.pass), t=$(round(elapsed; digits=3)) s, RMSE=$(round(rmse_val; digits=6))"
    return result
end


"""
    run_all_benchmarks(; save_results=true, solver=Rodas5P(), kwargs...) -> Dict

Run all registered benchmarks and return a summary dictionary.

# Arguments
- `save_results`: Write plain-text result files to `results/benchmarks/`.
- `solver`      : ODE solver to use for all benchmarks.

# Returns
`Dict{String, NamedTuple}` mapping benchmark IDs to result named-tuples.
"""
function run_all_benchmarks(; save_results = true, solver = Rodas5P(), kwargs...)
    results = Dict{String, Any}()

    for id in list_benchmarks()
        results[id] = try
            run_benchmark(id; solver = solver, kwargs...)
        catch e
            @warn "run_all_benchmarks: benchmark $id failed — $e"
            (id = id, sol = nothing, elapsed_time = NaN, pass = false, rmse_val = NaN)
        end
    end

    if save_results
        for (id, result) in results
            try
                save_benchmark_results(id, result)
            catch e
                @warn "save_benchmark_results($id) failed — $e"
            end
        end
    end

    n_pass = count(r -> r.pass, values(results))
    @info "run_all_benchmarks: $n_pass / $(length(results)) passed."
    return results
end


"""
    compare_to_reference(sol, ref_data; variable_idx=1, rtol=0.05) -> Bool

Compare a simulation trajectory to reference data.

# Arguments
- `sol`          : SciML solution (supports interpolation via `sol(t)`).
- `ref_data`     : `N × (1 + n_vars)` matrix; first column is time.
- `variable_idx` : Which column (1-based, after time) to compare.
- `rtol`         : Relative RMSE threshold for acceptance.

# Returns
`true` if `RMSE ≤ rtol × max(|y_ref|)`, `false` otherwise.
"""
function compare_to_reference(sol, ref_data; variable_idx = 1, rtol = 0.05)
    isnothing(sol) && return false
    isnothing(ref_data) && return false

    t_ref = ref_data[:, 1]
    y_ref = ref_data[:, 1 + variable_idx]

    try
        y_sol    = [sol(t)[variable_idx] for t in t_ref]
        err      = rmse(y_ref, y_sol)
        scale    = maximum(abs, y_ref)
        rel_err  = scale > 0 ? err / scale : err
        return rel_err <= rtol
    catch e
        @warn "compare_to_reference failed — $e"
        return false
    end
end


"""
    save_benchmark_results(id::String, result; output_dir="results/benchmarks")

Save a benchmark result to a plain-text file in `output_dir`.

Creates the directory if it does not exist.
"""
function save_benchmark_results(
    id        ::String,
    result;
    output_dir::String = "results/benchmarks",
)
    mkpath(output_dir)
    fname = joinpath(output_dir, "$(id)_result.txt")

    open(fname, "w") do f
        println(f, "# PowerSystemMultiphysics.jl Benchmark Result")
        println(f, "id           = $(result.id)")
        println(f, "pass         = $(result.pass)")
        println(f, "elapsed_s    = $(round(result.elapsed_time; digits=4))")
        println(f, "rmse         = $(round(result.rmse_val; digits=8))")
        println(f, "timestamp    = $(Dates.now())")
        if !isnothing(result.sol)
            println(f, "retcode      = $(result.sol.retcode)")
            println(f, "n_steps      = $(length(result.sol.t))")
        end
    end

    @info "Saved benchmark result: $fname"
    return fname
end


# ------------------------------------------------------------------ #
#  Internal helpers                                                   #
# ------------------------------------------------------------------ #

"""Return an analytical reference function for benchmark `id`, or `nothing`."""
function _get_reference_fn(id::String)
    id == "B1" && return () -> smib_analytical_reference()
    id == "B4" && return () -> joukowsky_surge_reference(L=1000.0, a=1200.0,
                                                         Q0=1.0, H0=100.0)
    return nothing
end
