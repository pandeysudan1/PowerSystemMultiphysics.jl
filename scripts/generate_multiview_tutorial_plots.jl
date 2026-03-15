ENV["GKSwstype"] = "100"

using ModelingToolkit
using OrdinaryDiffEq
using Plots
using PowerSystemMultiphysics

gr()

const ROOT = normpath(joinpath(@__DIR__, ".."))
const FIG_DIR = joinpath(ROOT, "results", "figures")
mkpath(FIG_DIR)

const T_STEP = 10.0
const T_END = 70.0
const P0_PU = 1.0
const P1_PU = 1.1

dispatch_step(t) = t < T_STEP ? P0_PU : P1_PU

function merge_two_phase(sol1, sol2)
    t = vcat(sol1.t, sol2.t[2:end])
    return t
end

function ode_view()
    case = (
        At = 1.0,
        D_turb = 0.10,
        omega_0 = 2 * pi * 50.0,
        H_gen = 5.0,
        D_damp = 1.5,
        K_e = 1.25,
        R_gov = 0.10,
        T_pilot = 0.05,
        T_servo = 0.30,
        T_water = 3.5,
    )

    function f!(du, u, _, t)
        x_gov, gate, q, omega, delta = u
        pref = dispatch_step(t)

        du[1] = (-(1 / case.R_gov) * omega - x_gov) / case.T_pilot
        du[2] = (x_gov + pref - gate) / case.T_servo
        du[3] = (-q + gate) / case.T_water

        pm = case.At * q - case.D_turb * omega
        pe = case.K_e * sin(delta)

        du[4] = (pm - pe - case.D_damp * omega) / (2 * case.H_gen)
        du[5] = case.omega_0 * omega
    end

    delta0 = asin(P0_PU / case.K_e)
    u0 = [0.0, P0_PU, P0_PU, 0.0, delta0]
    prob = ODEProblem(f!, u0, (0.0, T_END))
    sol = solve(prob, Rodas5P(); reltol = 1e-9, abstol = 1e-11, saveat = 0.05)

    t = sol.t
    omega = sol[4, :]
    freq = case.omega_0 .* (1 .+ omega) ./ (2 * pi)

    p = plot(
        t, freq;
        lw = 2.2,
        color = "#0b4f6c",
        label = "ODE frequency",
        xlabel = "Time [s]",
        ylabel = "Frequency [Hz]",
        title = "Tutorial Case (100 MW, +10% Load): Causal ODE View",
    )
    vline!(p, [T_STEP]; color = "#aa3a00", ls = :dash, lw = 1.2, label = "Load step")
    hline!(p, [50.0]; color = "#6c757d", ls = :dot, lw = 1.0, label = "50 Hz")
    savefig(p, joinpath(FIG_DIR, "tutorial_case_ode.png"))

    return (; t, freq)
end

function dae_view()
    local t = ModelingToolkit.t_nounits
    local D = ModelingToolkit.D

    @parameters H = 5.0 Dd = 1.5 K = 1.25 Tm = 0.5 omega0 = 2 * pi * 50.0
    @variables pm(t) = P0_PU omega(t) = 0.0 delta(t) = asin(P0_PU / 1.25) pe(t)

    pref = ifelse(t < T_STEP, P0_PU, P1_PU)

    eqs = [
        D(pm) ~ (pref - pm) / Tm,
        pe ~ K * sin(delta),
        D(omega) ~ (pm - pe - Dd * omega) / (2 * H),
        D(delta) ~ omega0 * omega,
    ]

    @named sys = ODESystem(eqs, t)
    ssys = structural_simplify(sys)

    u0 = [
        ssys.pm => P0_PU,
        ssys.omega => 0.0,
        ssys.delta => asin(P0_PU / 1.25),
    ]

    prob = ODEProblem(ssys, u0, (0.0, T_END))
    sol = solve(prob, Rodas5P(); reltol = 1e-9, abstol = 1e-11, saveat = 0.05)

    t = sol.t
    freq = 50.0 .* (1 .+ sol[ssys.omega])

    p = plot(
        t, freq;
        lw = 2.2,
        color = "#198754",
        label = "DAE frequency",
        xlabel = "Time [s]",
        ylabel = "Frequency [Hz]",
        title = "Tutorial Case (100 MW, +10% Load): Causal DAE View",
    )
    vline!(p, [T_STEP]; color = "#aa3a00", ls = :dash, lw = 1.2, label = "Load step")
    hline!(p, [50.0]; color = "#6c757d", ls = :dot, lw = 1.0, label = "50 Hz")
    savefig(p, joinpath(FIG_DIR, "tutorial_case_dae.png"))

    return (; t, freq)
end

function pde_view()
    params = WaterHammerParameters(L = 1000.0, a = 1200.0, D = 2.0, f = 0.015, N = 16)

    sys1 = elastic_pipeline_mol(params; H_in = 110.0, H_out = 100.0, Q_in = P0_PU, Q_out = P0_PU)
    ssys1 = structural_simplify(sys1)

    qname = "Q[16]"
    qvar1 = filter(v -> occursin(qname, string(v)), unknowns(ssys1))[1]

    u0_1 = [v => (occursin("H[", string(ModelingToolkit.getname(v))) ? 105.0 : P0_PU) for v in unknowns(ssys1)]
    prob1 = ODEProblem(ssys1, u0_1, (0.0, T_STEP))
    sol1 = solve(prob1, Rodas5P(); reltol = 1e-8, abstol = 1e-10, saveat = 0.05)

    sys2 = elastic_pipeline_mol(params; H_in = 110.0, H_out = 99.0, Q_in = P1_PU, Q_out = P1_PU)
    ssys2 = structural_simplify(sys2)

    vals1 = Dict(string(v) => sol1[v][end] for v in unknowns(ssys1))
    u0_2 = [v => vals1[string(v)] for v in unknowns(ssys2) if haskey(vals1, string(v))]

    prob2 = ODEProblem(ssys2, u0_2, (T_STEP, T_END))
    sol2 = solve(prob2, Rodas5P(); reltol = 1e-8, abstol = 1e-10, saveat = 0.05)

    qvar2 = filter(v -> occursin(qname, string(v)), unknowns(ssys2))[1]

    t = merge_two_phase(sol1, sol2)
    q = vcat(sol1[qvar1], sol2[qvar2][2:end])
    power_proxy = q

    p = plot(
        t, power_proxy;
        lw = 2.2,
        color = "#fd7e14",
        label = "PDE flow/power proxy",
        xlabel = "Time [s]",
        ylabel = "Per-unit response",
        title = "Tutorial Case (100 MW, +10% Load): Causal PDE View",
    )
    vline!(p, [T_STEP]; color = "#aa3a00", ls = :dash, lw = 1.2, label = "Load step")
    hline!(p, [P0_PU, P1_PU]; color = "#6c757d", ls = :dot, lw = 0.9, label = "")
    savefig(p, joinpath(FIG_DIR, "tutorial_case_pde.png"))

    return (; t, power_proxy)
end

function hybrid_view()
    local t = ModelingToolkit.t_nounits
    local D = ModelingToolkit.D

    @parameters H = 5.0 Dd = 1.5 Pm_p = P0_PU K = 1.25 omega0 = 2 * pi * 50.0
    @variables omega(t) = 0.0 delta(t) = asin(P0_PU / 1.25) pe(t)

    eqs = [
        pe ~ K * sin(delta),
        D(omega) ~ (Pm_p - pe - Dd * omega) / (2 * H),
        D(delta) ~ omega0 * omega,
    ]

    events = [T_STEP => [Pm_p ~ P1_PU]]
    @named sys = ODESystem(eqs, t; discrete_events = events)
    ssys = structural_simplify(sys)

    u0 = [
        ssys.omega => 0.0,
        ssys.delta => asin(P0_PU / 1.25),
    ]
    prob = ODEProblem(ssys, u0, (0.0, T_END))
    sol = solve(prob, Rodas5P(); reltol = 1e-9, abstol = 1e-11, saveat = 0.05)

    t = sol.t
    freq = 50.0 .* (1 .+ sol[ssys.omega])

    p = plot(
        t, freq;
        lw = 2.2,
        color = "#6f42c1",
        label = "Hybrid frequency",
        xlabel = "Time [s]",
        ylabel = "Frequency [Hz]",
        title = "Tutorial Case (100 MW, +10% Load): Causal Hybrid View",
    )
    vline!(p, [T_STEP]; color = "#aa3a00", ls = :dash, lw = 1.2, label = "Discrete event")
    hline!(p, [50.0]; color = "#6c757d", ls = :dot, lw = 1.0, label = "50 Hz")
    savefig(p, joinpath(FIG_DIR, "tutorial_case_hybrid.png"))

    return (; t, freq)
end

function acausal_view()
    sys1 = smib_hydro_system(P_base = 100e6, Pref = P0_PU)
    ssys1 = structural_simplify(sys1)

    g = 9.81
    A = 3.14
    L = 500.0
    f = 0.02
    d_h = 2.0
    kf = f * L / (2 * g * d_h * A^2)
    gal = g * A / L
    h_ss = gal * 290.0 / (kf * 900.0 + gal * 290.0)
    q_ss = 30.0 * sqrt(h_ss)
    pm_ss = 1.1 * sqrt(h_ss) * h_ss
    delta_ss = asin(pm_ss * 0.3 / (1.05 * 1.0))

    u0_1 = [
        ssys1.generator.delta => delta_ss,
        ssys1.generator.omega => 0.0,
        ssys1.penstock.Q => q_ss,
        ssys1.governor.x1 => 0.0,
        ssys1.governor.x2 => P0_PU,
        ssys1.turbine.h => h_ss,
    ]

    prob1 = ODEProblem(ssys1, u0_1, (0.0, T_STEP))
    sol1 = solve(prob1, Rodas5P(); reltol = 1e-8, abstol = 1e-10, saveat = 0.05)

    sys2 = smib_hydro_system(P_base = 100e6, Pref = P1_PU)
    ssys2 = structural_simplify(sys2)

    vals1 = Dict(string(v) => sol1[v][end] for v in unknowns(ssys1))
    u0_2 = [v => vals1[string(v)] for v in unknowns(ssys2) if haskey(vals1, string(v))]

    prob2 = ODEProblem(ssys2, u0_2, (T_STEP, T_END))
    sol2 = solve(prob2, Rodas5P(); reltol = 1e-8, abstol = 1e-10, saveat = 0.05)

    omega1 = sol1[ssys1.generator.omega]
    omega2 = sol2[ssys2.generator.omega]
    t = merge_two_phase(sol1, sol2)
    freq = 50.0 .* (1 .+ vcat(omega1, omega2[2:end]))

    p = plot(
        t, freq;
        lw = 2.2,
        color = "#d63384",
        label = "Acausal frequency",
        xlabel = "Time [s]",
        ylabel = "Frequency [Hz]",
        title = "Tutorial Case (100 MW, +10% Load): Acausal View",
    )
    vline!(p, [T_STEP]; color = "#aa3a00", ls = :dash, lw = 1.2, label = "Load step")
    hline!(p, [50.0]; color = "#6c757d", ls = :dot, lw = 1.0, label = "50 Hz")
    savefig(p, joinpath(FIG_DIR, "tutorial_case_acausal.png"))

    return (; t, freq)
end

function comparison_view(ode_res, dae_res, pde_res, hybrid_res, acausal_res)
    p = plot(
        ode_res.t, ode_res.freq;
        lw = 2.0,
        color = "#0b4f6c",
        label = "ODE",
        xlabel = "Time [s]",
        ylabel = "Response",
        title = "Tutorial Case (100 MW, +10% Load): Multi-View Comparison",
    )
    plot!(p, dae_res.t, dae_res.freq; lw = 2.0, color = "#198754", label = "DAE")
    plot!(p, hybrid_res.t, hybrid_res.freq; lw = 2.0, color = "#6f42c1", label = "Hybrid")
    plot!(p, acausal_res.t, acausal_res.freq; lw = 2.0, color = "#d63384", label = "Acausal")

    pde_scaled = 50.0 .* pde_res.power_proxy
    plot!(p, pde_res.t, pde_scaled; lw = 1.8, color = "#fd7e14", ls = :dash, label = "PDE proxy (scaled)")

    vline!(p, [T_STEP]; color = "#aa3a00", ls = :dash, lw = 1.2, label = "Load step")
    hline!(p, [50.0]; color = "#6c757d", ls = :dot, lw = 1.0, label = "50 Hz")
    savefig(p, joinpath(FIG_DIR, "tutorial_case_comparison.png"))
end

function main()
    println("Generating tutorial case-study plots (100 MW base, +10% load step at t=10 s)...")

    ode_res = ode_view()
    dae_res = dae_view()
    pde_res = pde_view()
    hybrid_res = hybrid_view()
    acausal_res = acausal_view()
    comparison_view(ode_res, dae_res, pde_res, hybrid_res, acausal_res)

    println("Saved tutorial figures:")
    println("  - ", joinpath(FIG_DIR, "tutorial_case_ode.png"))
    println("  - ", joinpath(FIG_DIR, "tutorial_case_dae.png"))
    println("  - ", joinpath(FIG_DIR, "tutorial_case_pde.png"))
    println("  - ", joinpath(FIG_DIR, "tutorial_case_hybrid.png"))
    println("  - ", joinpath(FIG_DIR, "tutorial_case_acausal.png"))
    println("  - ", joinpath(FIG_DIR, "tutorial_case_comparison.png"))
end

main()