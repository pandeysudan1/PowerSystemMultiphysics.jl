# ============================================================
# file: src/benchmarks/benchmark_registry.jl
# purpose: Formal registry of benchmark cases for PowerSystemMultiphysics.jl.
#          Defines the BenchmarkCase metadata struct and a global registry.
#          Each benchmark has a unique ID, description, reference source,
#          and a builder function that returns the ODEProblem.
# milestone: M7
# ============================================================

"""
    BenchmarkCase

Metadata struct for a single benchmark simulation case.

# Fields
- `id::String`: Unique benchmark identifier (e.g., "B1").
- `name::String`: Short descriptive name.
- `description::String`: One-paragraph description.
- `reference::String`: Bibliographic reference for validation data.
- `model_files::Vector{String}`: Source files containing the model.
- `tspan::Tuple{Float64,Float64}`: Simulation time span.
- `rtol::Float64`: Acceptance tolerance for validation (relative error).
- `builder::Function`: Function `() -> ODEProblem` that builds the benchmark.
"""
struct BenchmarkCase
    id::String
    name::String
    description::String
    reference::String
    model_files::Vector{String}
    tspan::Tuple{Float64,Float64}
    rtol::Float64
    builder::Function
end

"""
    BENCHMARK_REGISTRY

Global dictionary mapping benchmark ID strings to `BenchmarkCase` objects.
Populated by calls to `register_benchmark!`.
"""
const BENCHMARK_REGISTRY = Dict{String,BenchmarkCase}()

"""
    register_benchmark!(case::BenchmarkCase)

Add a benchmark case to the global registry. Errors if the ID is already registered.

# Arguments
- `case`: A `BenchmarkCase` to register.
"""
function register_benchmark!(case::BenchmarkCase)
    if haskey(BENCHMARK_REGISTRY, case.id)
        error("Benchmark '$(case.id)' is already registered. Use a unique ID.")
    end
    BENCHMARK_REGISTRY[case.id] = case
    @info "Registered benchmark $(case.id): $(case.name)"
    return case
end

"""
    list_benchmarks() -> Vector{String}

Return the IDs of all registered benchmark cases.
"""
function list_benchmarks()::Vector{String}
    return sort(collect(keys(BENCHMARK_REGISTRY)))
end

"""
    get_benchmark(id::String) -> BenchmarkCase

Retrieve a registered benchmark by ID.

# Arguments
- `id`: Benchmark identifier string (e.g., "B1").

# Returns
The corresponding `BenchmarkCase`.
"""
function get_benchmark(id::String)::BenchmarkCase
    haskey(BENCHMARK_REGISTRY, id) ||
        throw(ArgumentError("No benchmark with ID '$id' found. Available: $(list_benchmarks())"))
    return BENCHMARK_REGISTRY[id]
end

# ================================================================== #
#  B1 — SMIB classical swing equation                                #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B1",
    "SMIB Classical Swing Equation",
    "Classical two-state swing equation (SwingEquationSMIB) with a small " *
    "rotor-angle perturbation of +0.1 rad from the stable equilibrium. " *
    "Validates the causal ODE path and the Kundur (1994) §5.2 reference.",
    "Kundur (1994) Power System Stability and Control, §5.2",
    ["src/causal/ode/swing_equation.jl"],
    (0.0, 10.0),
    0.05,
    () -> begin
        @named sys  = SwingEquationSMIB()
        ssys        = structural_simplify(sys)
        delta0      = smib_equilibrium_angle(0.8, 1.05, 1.0, 0.3)
        u0 = [ssys.delta => delta0 + 0.1, ssys.omega => 0.0]
        ODEProblem(ssys, u0, (0.0, 10.0))
    end,
))

# ================================================================== #
#  B2 — SMIB classical DAE                                           #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B2",
    "SMIB Classical DAE (algebraic Pe)",
    "SMIBClassicalDAE: 2 ODE states (δ, ω) with Pe as an algebraic network " *
    "equation. Same perturbation as B1; validates the causal DAE path and " *
    "confirms structural_simplify correctly eliminates the algebraic variable.",
    "Kundur (1994) §5.2; Anderson & Fouad (2003) §6.1",
    ["src/causal/dae/generator_network_dae.jl"],
    (0.0, 10.0),
    0.05,
    () -> begin
        @named sys  = SMIBClassicalDAE()
        ssys        = structural_simplify(sys)
        delta0      = smib_dae_equilibrium_angle(0.8, 1.05, 1.0, 0.25, 0.1)
        u0 = [ssys.delta => delta0 + 0.1, ssys.omega => 0.0]
        ODEProblem(ssys, u0, (0.0, 10.0))
    end,
))

# ================================================================== #
#  B3 — SMIB with flux decay (3-state DAE)                           #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B3",
    "SMIB Flux Decay DAE (δ, ω, E_q′)",
    "SMIBFluxDecayDAE: 3 ODE states with salient-pole power formula. " *
    "Validates the flux decay dynamics; E_q′ starts 5 % above equilibrium.",
    "Kundur (1994) §5.3; Milano (2010) §4.3",
    ["src/causal/dae/generator_network_dae.jl"],
    (0.0, 20.0),
    0.05,
    () -> begin
        @named sys  = SMIBFluxDecayDAE()
        ssys        = structural_simplify(sys)
        delta0      = smib_dae_equilibrium_angle(0.8, 1.05, 1.0, 0.25, 0.1)
        u0 = [ssys.delta => delta0 + 0.1,
              ssys.omega => 0.0,
              ssys.E_qp  => 1.1]   # 5 % above nominal → triggers flux dynamics
        ODEProblem(ssys, u0, (0.0, 20.0))
    end,
))

# ================================================================== #
#  B4 — Water hammer elastic pipeline (MOL)                          #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B4",
    "Elastic Water Hammer Pipeline (MOL, N=10)",
    "elastic_pipeline_mol with N=10 spatial cells. Head initialized uniformly " *
    "at H_in = 100 m with zero flow; boundary H_out = 10 m drives wave propagation. " *
    "Validates the PDE / MOL causal path against the Joukowsky analytical reference.",
    "Chaudhry (2014) Applied Hydraulic Transients §3",
    ["src/causal/pde/pipeline_models.jl", "src/causal/pde/mol_discretization.jl"],
    (0.0, 2.0),
    0.10,
    () -> begin
        N      = 10
        H_in   = 100.0
        H_out  = 10.0
        Q_flow = 1.0
        params = WaterHammerParameters(L=1000.0, a=1200.0, D=0.5, f=0.015, N=N)
        sys    = elastic_pipeline_mol(params;
                    H_in=H_in, H_out=H_out, Q_in=Q_flow, Q_out=Q_flow)
        ssys   = structural_simplify(sys)
        # Uniform initial conditions (out of steady state → wave dynamics)
        sts    = unknowns(ssys)
        u0     = [s => (string(ModelingToolkit.getname(s))[1] == 'H' ? H_in : Q_flow)
                  for s in sts]
        ODEProblem(ssys, u0, (0.0, 2.0))
    end,
))

# ================================================================== #
#  B5 — Nonlinear hydro turbine step response                        #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B5",
    "Nonlinear Hydro Turbine ODE (q state)",
    "NonlinearHydroTurbine: single state q, T_w = 1 s. Starts from q₀ = 0.8 " *
    "(below equilibrium q_eq = 1.0). Validates the water-starting-time dynamics.",
    "IEEE Std 1207-2011 §5; Kundur (1994) §11.1",
    ["src/causal/ode/turbine_models.jl"],
    (0.0, 20.0),
    0.05,
    () -> begin
        @named sys = NonlinearHydroTurbine()
        ssys       = structural_simplify(sys)
        u0         = [ssys.q => 0.8]
        ODEProblem(ssys, u0, (0.0, 20.0))
    end,
))

# ================================================================== #
#  B6 — Acausal SMIB hydropower system                               #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B6",
    "Acausal SMIB Hydropower System (smib_hydro_system)",
    "Full acausal assembly: Reservoir → HydraulicPipe → HydroTurbine → " *
    "ClassicalGenerator → InfiniteBus with SpeedGovernor feedback. " *
    "6 states. Validates acausal composability hypothesis H1.",
    "Kundur (1994) §11; IEEE Std 1207-2011",
    ["src/acausal/assemblies/smib_hydro.jl"],
    (0.0, 30.0),
    0.05,
    () -> begin
        sys  = smib_hydro_system()
        ssys = structural_simplify(sys)
        # Compute equilibrium initial conditions
        g = 9.81; A = 3.14; L = 500.0; f = 0.02; D_h = 2.0
        K_f     = f * L / (2 * g * D_h * A^2)
        gAL     = g * A / L
        h_ss    = gAL * 290.0 / (K_f * 900.0 + gAL * 290.0)
        Q_ss    = 30.0 * sqrt(h_ss)
        Pm_ss   = 1.1 * sqrt(h_ss) * h_ss
        delta_ss = asin(Pm_ss * 0.3 / (1.05 * 1.0))
        u0 = [
            ssys.generator.delta => delta_ss + 0.05,  # small perturbation
            ssys.generator.omega => 0.0,
            ssys.penstock.Q      => Q_ss,
            ssys.governor.x1     => 0.0,
            ssys.governor.x2     => 1.0,
            ssys.turbine.h       => h_ss,
        ]
        ODEProblem(ssys, u0, (0.0, 30.0))
    end,
))

# ================================================================== #
#  B7 — Acausal hydropower plant with surge tank                     #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B7",
    "Acausal Hydropower Plant with Surge Tank (hydro_plant_system)",
    "Full acausal assembly with surge tank: 8 states. Validates the " *
    "surge-tank pressure oscillation model and multi-pipe connectivity.",
    "Kundur (1994) §11.3; Chaudhry (2014) §8",
    ["src/acausal/assemblies/hydro_plant.jl"],
    (0.0, 60.0),
    0.05,
    () -> begin
        sys  = hydro_plant_system()
        ssys = structural_simplify(sys)
        # Use default initial conditions (all zeros → system finds equilibrium)
        ODEProblem(ssys, [], (0.0, 60.0))
    end,
))

# ================================================================== #
#  B8 — Grid-forming IBG (Virtual Synchronous Machine)               #
# ================================================================== #
register_benchmark!(BenchmarkCase(
    "B8",
    "Grid-Forming IBG (Virtual Synchronous Machine)",
    "GridFormingIBG: 3 states (ω, δ, V_t). Virtual inertia J_vir = 0.1. " *
    "Step in P_ref at t=0, starting from V_t(0) = 0.95 (5 % voltage dip). " *
    "Validates IBG VSM dynamics and voltage recovery.",
    "Zhong & Weiss (2011); D'Arco & Suul (2014)",
    ["src/acausal/assemblies/ibg_test_system.jl"],
    (0.0, 2.0),
    0.05,
    () -> begin
        sys  = ibg_test_system(Pref = 0.5, mode = :grid_forming)
        ssys = structural_simplify(sys)
        u0   = [ssys.ibg.omega => 0.0,
                ssys.ibg.delta => 0.0,
                ssys.ibg.V_t   => 0.95]   # 5 % voltage perturbation
        ODEProblem(ssys, u0, (0.0, 2.0))
    end,
))
