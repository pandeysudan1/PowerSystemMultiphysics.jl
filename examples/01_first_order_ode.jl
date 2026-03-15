# ============================================================
# Example 01: First-Order ODE Blocks — Step Response
# ============================================================
# Milestone: M4
# Package:   PowerSystemMultiphysics.jl
#
# What this example demonstrates
# --------------------------------
# 1. How to construct a causal MTK ODESystem from @mtkmodel blocks.
# 2. How to call structural_simplify and build an ODEProblem.
# 3. How to solve and access both states and observed variables.
# 4. Validation against analytical solutions.
# 5. Comparison of FirstOrderLag, LeadLag, and WashoutFilter step responses.
#
# Expected outputs
# ----------------
#   - Console: parameter listings, steady-state checks, RMSE values
#   - Plot:    saved to results/figures/01_first_order_step_response.png
#
# Run from the package root:
#   julia --project=. examples/01_first_order_ode.jl
# ============================================================

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

using PowerSystemMultiphysics
using ModelingToolkit
using OrdinaryDiffEq
using Plots
using Printf

# Make results directory if absent
mkpath(joinpath(@__DIR__, "..", "results", "figures"))
const FIG_DIR = joinpath(@__DIR__, "..", "results", "figures")

println("=" ^ 60)
println("Example 01: First-Order ODE Blocks")
println("Package: PowerSystemMultiphysics.jl  |  Milestone: M4")
println("=" ^ 60)

# ------------------------------------------------------------------ #
#  Section 1: FirstOrderLag — step response                           #
# ------------------------------------------------------------------ #
println("\n--- Section 1: FirstOrderLag ---")

# Physical parameters
K_lag = 1.0   # unity gain
T_lag = 0.5   # 0.5 s time constant
U_step = 1.0  # unit step input

# Build the model.
# @mtkmodel FirstOrderLag has parameters K, T, u_in and state x(t).
# u_in is a constant parameter representing the (step) input.
@named lag = FirstOrderLag(K = K_lag, T = T_lag, u_in = U_step)
println("  System name  : ", nameof(lag))
println("  Equations    : ", equations(lag))

# Structural simplification: MTK analyses the equation graph,
# eliminates algebraic equations (y ~ x), and determines states.
ssys_lag = structural_simplify(lag)
println("  States after simplify  : ", unknowns(ssys_lag))
println("  Observed after simplify: ", observed(ssys_lag))

# Initial conditions: x starts at 0 (zero initial energy).
# The parameter u_in = U_step is already baked into the system via @mtkmodel.
u0_lag = [lag.x => 0.0]
tspan  = (0.0, 4.0)  # simulate 8 time constants

prob_lag = ODEProblem(ssys_lag, u0_lag, tspan)
sol_lag  = solve(prob_lag, Tsit5(); reltol = 1e-10, abstol = 1e-10)

println("  Solver retcode: ", sol_lag.retcode)
println("  Final x(t_end): ", sol_lag[lag.x][end], "  (expected ≈ $(K_lag * U_step))")

# Analytical solution: x(t) = K·U·(1 − exp(−t/T))
t_fine    = range(0.0, 4.0; length = 500)
x_analytical = @. K_lag * U_step * (1 - exp(-t_fine / T_lag))

# Access x(t) on the fine grid by interpolation
x_numerical = sol_lag(t_fine; idxs = lag.x).u

# RMSE between numerical and analytical
err_lag = rmse(x_numerical, x_analytical)
println("  RMSE vs analytical: ", round(err_lag; sigdigits = 4))
@assert err_lag < 1e-6 "FirstOrderLag RMSE too large: $err_lag"
println("  PASS: RMSE < 1e-6 ✓")

# ------------------------------------------------------------------ #
#  Section 2: LeadLag — step response                                 #
# ------------------------------------------------------------------ #
println("\n--- Section 2: LeadLag ---")

# Lead-lag with T1=0.5s, T2=2.0s, K=1.0, step input=1.0
K_ll = 1.0; T1_ll = 0.5; T2_ll = 2.0; U_ll = 1.0

@named ll = LeadLag(K = K_ll, T1 = T1_ll, T2 = T2_ll, u_in = U_ll)
ssys_ll = structural_simplify(ll)
println("  States: ", unknowns(ssys_ll))

# LeadLag needs longer tspan: T2=2s → need ~10×T2 = 20s for near-DC check
tspan_ll = (0.0, 30.0)   # 15 time constants
u0_ll    = [ll.x => 0.0]
prob_ll  = ODEProblem(ssys_ll, u0_ll, tspan_ll)
sol_ll   = solve(prob_ll, Tsit5(); reltol = 1e-10, abstol = 1e-10)
println("  Solver retcode: ", sol_ll.retcode)

# DC steady-state check at t = 30s (15 time constants: error < exp(-15) ≈ 3e-7)
y_ss_numerical = sol_ll(30.0; idxs = ll.y)
y_ss_expected  = K_ll * U_ll
println("  y(30s) = ", round(y_ss_numerical; sigdigits=6),
        "  expected ≈ ", y_ss_expected)
@assert abs(y_ss_numerical - y_ss_expected) < 1e-4 "LeadLag DC gain check failed"
println("  PASS: DC steady state ✓")

# Lead peak: at t→0+ with x(0)=0, y(0+) = K * (T1/T2) * U (initial value theorem)
# For T1=0.5, T2=2.0, K=1, U=1: y(0+) = 0.25 < K*U = 1
# (This is a LAG-dominant compensator: T1 < T2 → phase retard, y starts below K*U)
y_at_small_t = sol_ll(0.01; idxs = ll.y)
println("  y(t=0.01) = ", round(y_at_small_t; sigdigits=6),
        "  (y(0+) = K·T1/T2·U = ", K_ll*T1_ll/T2_ll*U_ll, " — lag-dominant, starts below K·U)")

# ------------------------------------------------------------------ #
#  Section 3: WashoutFilter — step response                           #
# ------------------------------------------------------------------ #
println("\n--- Section 3: WashoutFilter ---")

K_wo = 1.0; T_wo = 2.0; U_wo = 1.0

@named wo = WashoutFilter(K = K_wo, T_w = T_wo, u_in = U_wo)
ssys_wo = structural_simplify(wo)
println("  States: ", unknowns(ssys_wo))

# WashoutFilter also needs longer tspan for DC check
tspan_wo = (0.0, 30.0)   # 15 time constants for T_w=2s
u0_wo    = [wo.x => 0.0]
prob_wo  = ODEProblem(ssys_wo, u0_wo, tspan_wo)
sol_wo   = solve(prob_wo, Tsit5(); reltol = 1e-10, abstol = 1e-10)
println("  Solver retcode: ", sol_wo.retcode)

# DC check: y_ss = 0 for constant input (washout washes out DC)
y_wo_ss = sol_wo(30.0; idxs = wo.y)
println("  y(30s) = ", round(y_wo_ss; sigdigits=6), "  (expected ≈ 0)")
@assert abs(y_wo_ss) < 1e-4 "WashoutFilter DC gain check failed (y_ss=$(y_wo_ss))"
println("  PASS: DC washed out ✓")

# Peak value: K·U·exp(0) = K·U at t=0+ (initial value theorem)
y_wo_peak = sol_wo(0.001; idxs = wo.y)
println("  y(t≈0) = ", round(y_wo_peak; sigdigits=6), "  (expected ≈ $(K_wo * U_wo))")

# ------------------------------------------------------------------ #
#  Section 4: Plot all three responses                                 #
# ------------------------------------------------------------------ #
println("\n--- Section 4: Plotting ---")

# Use a common time grid for the plot (trim LeadLag/Washout to 12s for visual clarity)
t_plot      = range(0.0, 12.0; length = 300)
x_lag_plot  = sol_lag(t_plot; idxs = lag.x).u
x_anal_plot = @. K_lag * U_step * (1 - exp(-t_plot / T_lag))
y_ll_plot   = sol_ll(t_plot; idxs = ll.y).u
y_wo_plot   = sol_wo(t_plot; idxs = wo.y).u

p1 = plot(
    t_plot, x_lag_plot;
    label  = "FirstOrderLag (K=1, T=0.5s)",
    xlabel = "Time [s]",
    ylabel = "Output y(t)",
    lw = 2, color = :blue, legend = :right,
    title  = "First-Order Block Step Responses"
)
plot!(p1, t_plot, x_anal_plot;
    label     = "Analytical 1−exp(−t/0.5)",
    lw        = 2,
    linestyle = :dash,
    color     = :blue,
    alpha     = 0.6
)
plot!(p1, t_plot, y_ll_plot;
    label = "LeadLag (K=1, T1=0.5, T2=2) — lag-dominant",
    lw    = 2, color = :red
)
plot!(p1, t_plot, y_wo_plot;
    label = "WashoutFilter (K=1, T_w=2)",
    lw    = 2, color = :green
)
hline!(p1, [1.0]; label = "y_ss = 1.0", lw = 1, color = :black, linestyle = :dot)

fig_path = joinpath(FIG_DIR, "01_first_order_step_response.png")
savefig(p1, fig_path)
println("  Figure saved → ", fig_path)

# ------------------------------------------------------------------ #
#  Section 5: Summary table                                           #
# ------------------------------------------------------------------ #
println("\n--- Summary ---")
println("  Model              | States | y_ss  | RMSE vs analytical")
println("  ───────────────────┼────────┼───────┼───────────────────")
@printf "  %-18s | %6d | %5.3f | %.2e\n" "FirstOrderLag"  length(unknowns(ssys_lag)) sol_lag[lag.x][end]  err_lag
@printf "  %-18s | %6d | %5.3f | %s\n"   "LeadLag"        length(unknowns(ssys_ll))  y_ss_numerical       "N/A"
@printf "  %-18s | %6d | %5.3f | %s\n"   "WashoutFilter"  length(unknowns(ssys_wo))  y_wo_ss              "N/A"

println("\n✓  Example 01 complete.")
