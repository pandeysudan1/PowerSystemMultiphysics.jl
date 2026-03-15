# ============================================================
# Example 07: Minimal Acausal Systems — Rotational Chain + Hydraulic Chain
# ============================================================
# Milestone: M5
# Package:   PowerSystemMultiphysics.jl
#
# What this example demonstrates
# --------------------------------
# Part A: Rotational chain
#   A constant torque drives a rotating inertia connected to a viscous damper
#   and a fixed ground.  This is the simplest possible connected acausal system.
#
#   Topology:
#     ConstantTorque ─── RotationalInertia ─── RotationalDamper ─── RotationalGround
#
#   Physics:  J · dω/dt = τ_const − b · ω
#   Analytical step response: ω(t) = (τ/b) · (1 − exp(−t · b/J))
#   Steady state: ω_ss = τ/b
#
# Part B: Hydraulic chain
#   A reservoir (high head) drives flow through a pipe to a tailwater (low head).
#
#   Topology:
#     Reservoir(H=300m) ─── HydraulicPipe(L=500m) ─── Tailwater(H=50m)
#
#   Physics:  dQ/dt = (g·A/L)·(H_a − H_b) − (f·L)/(2g·D·A²)·Q·|Q|
#   Analytical steady state:  Q_ss = √[2g²A³D·ΔH/(f·L²)]
#
# Key learning goals
# ------------------
#   1. How @connector, @mtkmodel, @components, connect() work together.
#   2. How structural_simplify handles multi-component connected systems.
#   3. Contrast with Path A (causal): the topology drives causality automatically.
#   4. Validation against analytical steady-state expressions.
#
# Run from package root:
#   julia --project=. examples/07_acausal_smib_hydro.jl
# ============================================================

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

using PowerSystemMultiphysics
using ModelingToolkit
using OrdinaryDiffEq
using Plots
using Printf

mkpath(joinpath(@__DIR__, "..", "results", "figures"))
const FIG_DIR = joinpath(@__DIR__, "..", "results", "figures")

println("=" ^ 62)
println("Example 07: Minimal Acausal Systems  |  Milestone: M5")
println("=" ^ 62)

# ================================================================== #
#  Part A: Rotational chain                                            #
# ================================================================== #
println("\n===  Part A: Rotational Chain  ===")

# Parameters
J_val  = 2.0    # kg·m²
b_val  = 0.5    # N·m·s/rad
tau_val = 1.0   # N·m (constant driving torque)

# Analytical steady-state and time constant
omega_ss_anal = tau_val / b_val        # = 2.0 rad/s
tau_c_anal    = J_val / b_val          # = 4.0 s

println("  Parameters: J=$(J_val) kg·m², b=$(b_val) N·m·s/rad, τ=$(tau_val) N·m")
println("  Analytical: ω_ss = $(omega_ss_anal) rad/s, τ_c = $(tau_c_anal) s")

# ------------------------------------------------------------------ #
#  Build acausal system in-line using connect()                       #
# Note: for a full assembly, see src/acausal/assemblies/             #
# ------------------------------------------------------------------ #

@mtkmodel RotationalChain begin
    @parameters begin
        J = 1.0; b = 0.5; tau_drv = 1.0
    end
    @components begin
        source  = ConstantTorque(tau_const = tau_drv)
        inertia = RotationalInertia(J = J)
        damper  = RotationalDamper(b = b)
        ground  = RotationalGround()
    end
    @equations begin
        connect(source.flange,   inertia.flange_a)
        connect(inertia.flange_b, damper.flange_a)
        connect(damper.flange_b,  ground.flange)
    end
end

@named rot = RotationalChain(J = J_val, b = b_val, tau_drv = tau_val)
ssys_rot = structural_simplify(rot)
println("  States after simplify: ", unknowns(ssys_rot))

u0_rot  = [rot.inertia.phi => 0.0, rot.inertia.w => 0.0]
tspan_rot = (0.0, 40.0)   # 10 time constants for tight steady-state check
prob_rot  = ODEProblem(ssys_rot, u0_rot, tspan_rot)
sol_rot   = solve(prob_rot, Tsit5(); reltol = 1e-10, abstol = 1e-10)

println("  Solver retcode: ", sol_rot.retcode)
omega_ss_num = sol_rot(40.0; idxs = rot.inertia.w)
println("  ω(40s) numerical = ", round(omega_ss_num; sigdigits=6),
        "  (analytical = $(omega_ss_anal))")
@assert abs(omega_ss_num - omega_ss_anal) < 1e-3 "Rotational chain steady-state failed"
println("  PASS: rotational chain steady state ✓")

# Analytical check: ω(t) = ω_ss · (1 − exp(−t/τ_c))
t_rot_eval = range(0.0, 40.0; length = 300)
omega_num  = sol_rot(t_rot_eval; idxs = rot.inertia.w).u
omega_anal = @. omega_ss_anal * (1 - exp(-t_rot_eval / tau_c_anal))
err_rot = sqrt(sum(abs2.(omega_num .- omega_anal)) / length(omega_num))
println("  RMSE vs analytical: ", round(err_rot; sigdigits=4))
@assert err_rot < 1e-4 "Rotational chain RMSE too large: $err_rot"
println("  PASS: RMSE < 1e-4 ✓")

# ================================================================== #
#  Part B: Hydraulic chain                                             #
# ================================================================== #
println("\n===  Part B: Hydraulic Chain  ===")

# Parameters
H_up_val = 300.0   # m   (upstream head)
H_dn_val =  50.0   # m   (downstream tailwater)
L_val    = 500.0   # m
A_val    =   3.14  # m²
f_val    =   0.02  # [-]
D_val    =   2.0   # m
g        =   9.81  # m/s²
Q0_val   =  30.0   # m³/s (initial guess)

# Analytical steady-state flow (Darcy-Weisbach)
dH = H_up_val - H_dn_val
Q_ss_anal = sqrt(2 * g^2 * A_val^3 * D_val * dH / (f_val * L_val^2))
println("  Parameters: H_up=$(H_up_val)m, H_dn=$(H_dn_val)m, L=$(L_val)m, A=$(A_val)m²")
println("  Analytical: Q_ss = ", round(Q_ss_anal; sigdigits=6), " m³/s")

@mtkmodel HydraulicChain begin
    @components begin
        upstream = Reservoir(H_res = 300.0)
        pipe     = HydraulicPipe(L=500.0, A=3.14, f=0.02, D_hyd=2.0)
        tailw    = Tailwater(H_tail = 50.0)
    end
    @equations begin
        connect(upstream.port, pipe.port_a)
        connect(pipe.port_b,   tailw.port)
    end
end

@named hyd = HydraulicChain()
ssys_hyd = structural_simplify(hyd)
println("  States after simplify: ", unknowns(ssys_hyd))

u0_hyd   = [hyd.pipe.Q => Q0_val]
tspan_hyd = (0.0, 200.0)   # long enough to reach steady state
prob_hyd  = ODEProblem(ssys_hyd, u0_hyd, tspan_hyd)
sol_hyd   = solve(prob_hyd, Tsit5(); reltol = 1e-10, abstol = 1e-10)

println("  Solver retcode: ", sol_hyd.retcode)
Q_ss_num = sol_hyd(200.0; idxs = hyd.pipe.Q)
println("  Q(200s) numerical = ", round(Q_ss_num; sigdigits=6),
        "  (analytical = ", round(Q_ss_anal; sigdigits=6), ")")
@assert abs(Q_ss_num - Q_ss_anal) / Q_ss_anal < 1e-4 "Hydraulic chain steady-state failed"
println("  PASS: hydraulic chain steady state ✓")

# ================================================================== #
#  Part C: Plotting                                                    #
# ================================================================== #
println("\n===  Part C: Plotting  ===")

# Plot A: rotational chain
p_rot = plot(
    t_rot_eval, omega_num;
    label     = "ω(t) numerical",
    xlabel    = "Time [s]", ylabel = "Angular velocity ω [rad/s]",
    lw = 2, color = :blue,
    title     = "Part A: Rotational Chain  (J=$(J_val), b=$(b_val), τ=$(tau_val) N·m)"
)
plot!(p_rot, t_rot_eval, omega_anal;
    label = "Analytical ω_ss·(1−exp(−t/τ_c))",
    lw = 2, linestyle = :dash, color = :blue, alpha = 0.6
)
hline!(p_rot, [omega_ss_anal]; label = "ω_ss = $(omega_ss_anal) rad/s",
    lw = 1, color = :black, linestyle = :dot)

# Plot B: hydraulic chain
t_hyd_plot = range(0.0, 200.0; length = 400)
Q_plot     = sol_hyd(t_hyd_plot; idxs = hyd.pipe.Q).u

p_hyd = plot(
    t_hyd_plot, Q_plot;
    label  = "Q(t) numerical",
    xlabel = "Time [s]", ylabel = "Flow rate Q [m³/s]",
    lw = 2, color = :red,
    title  = "Part B: Hydraulic Chain  (H_up=300m, H_dn=50m, L=500m)"
)
hline!(p_hyd, [Q_ss_anal]; label = "Q_ss = $(round(Q_ss_anal; sigdigits=4)) m³/s",
    lw = 1, color = :black, linestyle = :dot)

fig_path = joinpath(FIG_DIR, "07_acausal_minimal_systems.png")
savefig(plot(p_rot, p_hyd; layout=(2,1), size=(900,600)), fig_path)
println("  Figure saved → ", fig_path)

# ================================================================== #
#  Part D: Summary                                                     #
# ================================================================== #
println("\n===  Summary  ===")
println("  System          | States | Final value        | RMSE / error")
println("  ────────────────┼────────┼────────────────────┼──────────────")
@printf "  %-15s | %6d | ω_ss = %6.4f rad/s | %.2e\n" "Rotational chain" length(unknowns(ssys_rot)) omega_ss_num err_rot
@printf "  %-15s | %6d | Q_ss = %6.4f m³/s  | %.2e (rel)\n" "Hydraulic chain" length(unknowns(ssys_hyd)) Q_ss_num abs(Q_ss_num-Q_ss_anal)/Q_ss_anal

println("\n--- Acausal vs. Causal comparison note ---")
println("  The rotational chain above is equivalent to the causal FirstOrderLag:")
println("    G(s) = (1/b) / (1 + (J/b)·s)")
println("    K = 1/b = $(1/b_val),  T = J/b = $(J_val/b_val) s")
println("  The acausal model uses connect() topology → causality is implicit.")
println("  The causal model uses u_in → x → y signal flow → causality is explicit.")
println("  See example 11 (causal_vs_acausal) for a systematic comparison.")

println("\n✓  Example 07 complete.")
