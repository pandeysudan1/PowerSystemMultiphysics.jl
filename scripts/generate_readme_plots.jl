ENV["GKSwstype"] = "100"

using OrdinaryDiffEq
using Plots

gr()

const ROOT = normpath(joinpath(@__DIR__, ".."))
const FIG_DIR = joinpath(ROOT, "results", "figures")
mkpath(FIG_DIR)

function trollheim_like_case()
    return (
        At = 1.0,
        D_turb = 0.12,
        omega_0 = 2π * 50.0,
        H_gen = 5.0,
        D_damp = 1.8,
        K_e = 1.10,
        R_gov = 0.10,
        T_pilot = 0.04,
        T_servo = 0.25,
        T_water = 3.5,
        t_step = 10.0,
        t_end = 70.0,
        S_base = 150.0,
        P0_MW = 75.0,
        P1_MW = 90.0,
    )
end

dispatch_profile(t, case, P0_pu, P1_pu) = t < case.t_step ? P0_pu : P1_pu

function reduced_smib_dynamics!(du, u, case, t)
    x_gov, gate, q, omega, delta = u

    P0_pu = case.P0_MW / case.S_base
    P1_pu = case.P1_MW / case.S_base
    Pref = dispatch_profile(t, case, P0_pu, P1_pu)

    du[1] = (-(1 / case.R_gov) * omega - x_gov) / case.T_pilot
    du[2] = (x_gov + Pref - gate) / case.T_servo
    du[3] = (-q + gate) / case.T_water

    Pm = case.At * q - case.D_turb * omega
    Pe = case.K_e * sin(delta)

    du[4] = (Pm - Pe - case.D_damp * omega) / (2 * case.H_gen)
    du[5] = case.omega_0 * omega
end

function build_problem(case)
    P0_pu = case.P0_MW / case.S_base
    delta0 = asin(P0_pu / case.K_e)
    u0 = [0.0, P0_pu, P0_pu, 0.0, delta0]
    return ODEProblem(reduced_smib_dynamics!, u0, (0.0, case.t_end), case)
end

function simulate_dispatch_step()
    case = trollheim_like_case()
    P0_pu = case.P0_MW / case.S_base
    P1_pu = case.P1_MW / case.S_base

    println("Solving reduced Trollheim-like SMIB dispatch model...")
    prob = build_problem(case)
    sol = solve(prob, Rodas5P(); reltol = 1e-9, abstol = 1e-11, saveat = 0.02)

    return (; case, P0_pu, P1_pu, sol)
end

function save_figures()
    println("Starting README plot generation with PowerSystemMultiphysics.jl ...")
    result = simulate_dispatch_step()
    case = result.case

    t_freq = result.sol.t
    x_gov = result.sol[1, :]
    gate = result.sol[2, :]
    Q = result.sol[3, :]
    ω = result.sol[4, :]
    δ = result.sol[5, :]

    Pm = case.At .* Q .- case.D_turb .* ω
    Pe = case.K_e .* sin.(δ)

    freq_hz = case.omega_0 .* (1 .+ ω) ./ (2π)
    Pref = ifelse.(t_freq .< case.t_step, result.P0_pu, result.P1_pu)
    flow_pu = Q

    default(fontfamily = "Computer Modern", legend = :best)

    println("Saving frequency plot...")
    p1 = plot(
        t_freq, freq_hz;
        lw = 2.4,
        color = "#0b4f6c",
        label = "Generator frequency",
        xlabel = "Time [s]",
        ylabel = "Frequency [Hz]",
        title = "Trollheim-Like Hydro SMIB: Frequency Response",
    )
    vline!(p1, [case.t_step]; color = "#aa3a00", lw = 1.4, ls = :dash, label = "Dispatch step")
    hline!(p1, [50.0]; color = "#495057", lw = 1.1, ls = :dot, label = "Nominal 50 Hz")
    savefig(p1, joinpath(FIG_DIR, "readme_smib_afc_frequency.png"))

    println("Saving power plot...")
    p2 = plot(
        t_freq, Pm;
        lw = 2.4,
        color = "#198754",
        label = "Mechanical power Pm",
        xlabel = "Time [s]",
        ylabel = "Power [pu on 150 MVA base]",
        title = "Trollheim-Like Hydro SMIB: Active Power Tracking",
    )
    plot!(p2, t_freq, Pe; lw = 2.4, color = "#6f42c1", label = "Electrical export Pe")
    plot!(p2, t_freq, Pref; lw = 1.8, color = "#aa3a00", ls = :dash, label = "Dispatch target")
    vline!(p2, [case.t_step]; color = "#aa3a00", lw = 1.2, ls = :dot, label = "")
    savefig(p2, joinpath(FIG_DIR, "readme_smib_afc_power.png"))

    println("Saving governor-gate plot...")
    p3 = plot(
        t_freq, gate;
        lw = 2.4,
        color = "#d63384",
        label = "Governor gate",
        xlabel = "Time [s]",
        ylabel = "Gate command [pu]",
        title = "Trollheim-Like Hydro SMIB: Governor Gate",
    )
    plot!(p3, t_freq, Pref; lw = 1.8, color = "#aa3a00", ls = :dash, label = "Dispatch target")
    vline!(p3, [case.t_step]; color = "#aa3a00", lw = 1.2, ls = :dot, label = "")
    savefig(p3, joinpath(FIG_DIR, "readme_smib_afc_governor_gate.png"))

    println("Saving penstock-flow plot...")
    p4 = plot(
        t_freq, flow_pu;
        lw = 2.3,
        color = "#fd7e14",
        label = "Penstock flow q",
        xlabel = "Time [s]",
        ylabel = "Flow state [pu]",
        title = "Trollheim-Like Hydro SMIB: Penstock Flow",
    )
    plot!(p4, t_freq, gate; lw = 1.7, color = "#d63384", ls = :dash, label = "Governor gate")
    vline!(p4, [case.t_step]; color = "#aa3a00", lw = 1.2, ls = :dot, label = "")
    savefig(p4, joinpath(FIG_DIR, "readme_smib_afc_penstock_flow.png"))

    println("Saving governor-pilot plot...")
    p5 = plot(
        t_freq, x_gov;
        lw = 2.3,
        color = "#0b4f6c",
        label = "Governor pilot state",
        xlabel = "Time [s]",
        ylabel = "Pilot state [pu]",
        title = "Trollheim-Like Hydro SMIB: Governor Pilot State",
    )
    plot!(p5, t_freq, ω; lw = 1.7, color = "#495057", ls = :dash, label = "Speed deviation ω")
    vline!(p5, [case.t_step]; color = "#aa3a00", lw = 1.2, ls = :dot, label = "")
    savefig(p5, joinpath(FIG_DIR, "readme_smib_afc_governor_pilot.png"))

    println("Saving rotor-angle plot...")
    p6 = plot(
        t_freq, δ;
        lw = 2.3,
        color = "#495057",
        label = "Rotor angle δ",
        xlabel = "Time [s]",
        ylabel = "Rotor angle [rad]",
        title = "Trollheim-Like Hydro SMIB: Rotor Angle",
    )
    vline!(p6, [case.t_step]; color = "#aa3a00", lw = 1.2, ls = :dash, label = "Dispatch step")
    savefig(p6, joinpath(FIG_DIR, "readme_smib_afc_rotor_angle.png"))

    println("Saved README figures:")
    println("  - ", joinpath(FIG_DIR, "readme_smib_afc_frequency.png"))
    println("  - ", joinpath(FIG_DIR, "readme_smib_afc_power.png"))
    println("  - ", joinpath(FIG_DIR, "readme_smib_afc_governor_gate.png"))
    println("  - ", joinpath(FIG_DIR, "readme_smib_afc_penstock_flow.png"))
    println("  - ", joinpath(FIG_DIR, "readme_smib_afc_governor_pilot.png"))
    println("  - ", joinpath(FIG_DIR, "readme_smib_afc_rotor_angle.png"))
    println("Dispatch target: $(round(result.P0_pu; digits=3)) -> $(round(result.P1_pu; digits=3)) pu")
    println("Frequency range: $(round(minimum(freq_hz); digits=4)) - $(round(maximum(freq_hz); digits=4)) Hz")
    println("Final electrical export: $(round(Pe[end]; digits=4)) pu")
end

save_figures()
