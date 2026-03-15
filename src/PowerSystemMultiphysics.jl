module PowerSystemMultiphysics

using ModelingToolkit
using OrdinaryDiffEq
using SciMLBase
using LinearAlgebra

# @mtkmodel-generated constructors look up `D` and `t` in the enclosing
# module's namespace at runtime.  Neither is exported by ModelingToolkit 9,
# so we bind them explicitly here so every included file can use them.
const D = ModelingToolkit.D                # Differential(t_nounits)
const t = ModelingToolkit.t_nounits        # canonical MTK independent variable

# Core
include("core/types.jl")
include("core/parameters.jl")
include("core/utilities.jl")
include("core/versioning.jl")
include("core/initialization.jl")
include("core/analysispoints.jl")

# Causal ODE models
include("causal/ode/first_order_blocks.jl")
include("causal/ode/second_order_blocks.jl")
include("causal/ode/swing_equation.jl")
include("causal/ode/governor_models.jl")
include("causal/ode/turbine_models.jl")
include("causal/ode/load_models.jl")

# Causal DAE models
include("causal/dae/generator_network_dae.jl")
include("causal/dae/algebraic_loadflow_blocks.jl")
include("causal/dae/constrained_components.jl")

# Causal PDE models
include("causal/pde/mol_discretization.jl")
include("causal/pde/pipeline_models.jl")
include("causal/pde/waterhammer_models.jl")

# Causal hybrid models
include("causal/hybrid/switched_models.jl")
include("causal/hybrid/events.jl")
include("causal/hybrid/surrogate_wrappers.jl")

# Acausal connectors
include("acausal/connectors/hydraulic.jl")
include("acausal/connectors/rotational.jl")
include("acausal/connectors/electrical.jl")
include("acausal/connectors/thermal.jl")
include("acausal/connectors/signal.jl")

# Acausal components
include("acausal/components/reservoir.jl")
include("acausal/components/pipe.jl")
include("acausal/components/surge_tank.jl")
include("acausal/components/turbine.jl")
include("acausal/components/governor.jl")
include("acausal/components/generator.jl")
include("acausal/components/transformer.jl")
include("acausal/components/line.jl")
include("acausal/components/load.jl")
include("acausal/components/sensor_blocks.jl")

# Acausal assemblies
include("acausal/assemblies/smib_hydro.jl")
include("acausal/assemblies/hydro_plant.jl")
include("acausal/assemblies/ibg_test_system.jl")
include("acausal/assemblies/multi_domain_demo.jl")

# Benchmarks
include("benchmarks/benchmark_registry.jl")
include("benchmarks/benchmark_utils.jl")
include("benchmarks/reference_cases.jl")

# Control
include("control/linearization.jl")
include("control/operating_points.jl")
include("control/ap_wrappers.jl")
include("control/controller_templates.jl")

export
    # Core types
    AbstractPowerSystemComponent,
    AbstractCausalComponent,
    AbstractAcausalComponent,
    ComponentParameters,
    # Core parameter structs
    SwingParameters,
    HydroTurbineParameters,
    GovernorIEEEG1Parameters,
    PenstockParameters,
    WaterHammerParameters,
    GeneratorParameters,
    ExciterParameters,
    AVRParameters,
    # Core utilities
    water_starting_time,
    joukowsky_surge,
    per_unit,
    from_per_unit,
    rmse,
    # Causal ODE — first-order blocks  (M4)
    FirstOrderLag,
    LeadLag,
    WashoutFilter,
    # Causal ODE — second-order blocks  (M4)
    SecondOrderOscillator,
    TwoPoleFilter,
    # Causal ODE — swing equation  (M4)
    SwingEquation,
    SwingEquationSMIB,
    smib_equilibrium_angle,
    # Causal ODE — governors  (M4)
    DroopGovernor,
    IEEEG1Governor,
    # Causal DAE — SMIB generator + network  (M4)
    SMIBClassicalDAE,
    smib_dae_equilibrium_angle,
    SMIBFluxDecayDAE,
    # Causal DAE — load flow blocks  (M4)
    TwoBusLoadFlow,
    SMIBPowerBalance,
    # Causal DAE — constrained generator components  (M4)
    FluxDecayGenerator,
    RoundRotorGenerator,
    # Causal PDE — pipeline / water hammer (M4)
    uniform_grid,
    cell_width,
    central_diff_matrix,
    upwind_diff_matrix,
    mol_boundary_vector,
    incompressible_pipeline_mol,
    elastic_pipeline_mol,
    waterhammer_mol,
    joukowsky_reference,
    # Causal ODE — turbines  (M4)
    NonlinearHydroTurbine,
    LinearHydroTurbine,
    ReheatSteamTurbine,
    # Causal ODE — loads  (M4)
    ZIPLoad,
    FrequencyDependentLoad,
    DynamicLoad,
    # Acausal connectors  (M5)
    HydraulicPort,
    RotationalPort,
    ElectricalPin,
    PhasorPin,
    BusPin,
    ThermalPort,
    RealInput,
    RealOutput,
    # Acausal hydraulic components  (M5)
    Reservoir,
    Tailwater,
    HydraulicPipe,
    HydraulicResistor,
    SurgeTank,
    # Acausal rotational components  (M5)
    RotationalGround,
    RotationalInertia,
    RotationalDamper,
    RotationalSpring,
    ConstantTorque,
    ClassicalGenerator,
    # Acausal hydro turbine-governor  (M5)
    HydroTurbine,
    SpeedGovernor,
    # Acausal sensors  (M5)
    SpeedSensor,
    HydraulicHeadSensor,
    # Acausal electrical network  (M5)
    Transformer,
    TransmissionLine,
    # Acausal electrical boundaries  (M5)
    InfiniteBus,
    ConstantPQLoad,
    # Acausal assemblies  (M5)
    smib_hydro_system,
    hydro_plant_system,
    multi_domain_demo_system,
    GridFormingIBG,
    GridFollowingIBG,
    ibg_test_system,
    # Causal hybrid models  (M4)
    fault_on_off_smib,
    mode_switched_load,
    neural_surrogate_component,
    lookup_table_component,
    smib_fault_discrete_events,
    load_shed_discrete_events,
    breaker_open_event,
    # Control templates  (M8)
    PIDController,
    LeadLagController,
    DroopController,
    DeadBand,
    # Initialization  (M6)
    sequential_initialization,
    powerflow_warmstart,
    homotopy_initialization,
    guess_propagation,
    # Analysis points  (M8)
    add_analysis_point!,
    list_analysis_points,
    linearize_at_operating_point,
    # Linearization / control analysis  (M8)
    linearize_system,
    compute_eigenvalues,
    frequency_sweep,
    # Operating points  (M8)
    OperatingPoint,
    find_operating_point,
    validate_operating_point,
    # Control wrappers  (M8)
    insert_governor_ap,
    insert_avr_ap,
    get_loop_transfer_function,
    # Benchmark registry  (M7)
    BenchmarkCase,
    BENCHMARK_REGISTRY,
    register_benchmark!,
    list_benchmarks,
    get_benchmark,
    # Benchmark utilities  (M7)
    run_benchmark,
    run_all_benchmarks,
    compare_to_reference,
    save_benchmark_results,
    # Reference cases  (M7)
    smib_analytical_reference,
    joukowsky_surge_reference,
    load_reference_csv

end # module
