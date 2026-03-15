using Test
using PowerSystemMultiphysics
using ModelingToolkit
using OrdinaryDiffEq

# ============================================================
# Tests for src/causal/ode/  — Milestone M4
# Covers: FirstOrderLag, LeadLag, WashoutFilter,
#         SecondOrderOscillator, TwoPoleFilter,
#         SwingEquation, SwingEquationSMIB,
#         DroopGovernor
# ============================================================

# ------------------------------------------------------------------ #
#  Helpers                                                            #
# ------------------------------------------------------------------ #

"""Solve model to steady state, return final value of variable `var`."""
function steady_state(sys, var, u0_map, tspan = (0.0, 100.0); kwargs...)
    ssys = structural_simplify(sys)
    prob = ODEProblem(ssys, u0_map, tspan; kwargs...)
    sol  = solve(prob, Tsit5(); reltol = 1e-12, abstol = 1e-12, saveat = tspan[2])
    return sol[var][end]
end

"""RMSE between two vectors."""
_rmse(a, b) = sqrt(sum(abs2.(a .- b)) / length(a))


# ================================================================== #
#  1. FirstOrderLag                                                    #
# ================================================================== #
@testset "FirstOrderLag" begin

    @testset "construction" begin
        @named lag = FirstOrderLag(K = 2.0, T = 0.5, u_in = 1.0)
        @test lag isa ODESystem
        ssys = structural_simplify(lag)
        # Exactly one ODE state after simplification
        @test length(unknowns(ssys)) == 1
        # y is algebraic → should appear in observed
        @test length(observed(ssys)) == 1
    end

    @testset "step response matches analytical" begin
        K_val = 1.0; T_val = 0.5; U_val = 1.0
        @named lag = FirstOrderLag(K = K_val, T = T_val, u_in = U_val)
        ssys = structural_simplify(lag)
        prob = ODEProblem(ssys, [lag.x => 0.0], (0.0, 5.0))
        sol  = solve(prob, Tsit5(); reltol = 1e-10, abstol = 1e-10)
        @test SciMLBase.successful_retcode(sol.retcode)

        t_eval  = range(0.0, 5.0; length = 200)
        x_num   = sol(t_eval; idxs = lag.x).u
        x_anal  = @. K_val * U_val * (1 - exp(-t_eval / T_val))
        @test _rmse(x_num, x_anal) < 1e-6
    end

    @testset "DC steady state" begin
        # For constant input U, x_ss = K·U
        K_val = 3.0; U_val = 0.5
        @named lag = FirstOrderLag(K = K_val, T = 2.0, u_in = U_val)
        x_ss = steady_state(lag, lag.x, [lag.x => 0.0])
        @test isapprox(x_ss, K_val * U_val; rtol = 1e-6)
    end

    @testset "unity gain (K=1) output equals state" begin
        @named lag = FirstOrderLag(K = 1.0, T = 1.0, u_in = 1.0)
        ssys = structural_simplify(lag)
        prob = ODEProblem(ssys, [lag.x => 0.0], (0.0, 10.0))
        sol  = solve(prob, Tsit5(); reltol = 1e-10, abstol = 1e-10)
        # y = x at all times (K=1 → y ~ x)
        t_check = [1.0, 2.0, 5.0]
        for t in t_check
            x_t = sol(t; idxs = lag.x)
            y_t = sol(t; idxs = lag.y)
            @test isapprox(x_t, y_t; rtol = 1e-8)
        end
    end
end


# ================================================================== #
#  2. LeadLag                                                          #
# ================================================================== #
@testset "LeadLag" begin

    @testset "construction" begin
        @named ll = LeadLag(K = 1.0, T1 = 0.5, T2 = 2.0, u_in = 1.0)
        @test ll isa ODESystem
        ssys = structural_simplify(ll)
        @test length(unknowns(ssys)) == 1    # one lag state
        @test length(observed(ssys)) == 1    # y is observed
    end

    @testset "DC gain = K" begin
        K_val = 2.5; U_val = 0.8
        @named ll = LeadLag(K = K_val, T1 = 0.3, T2 = 1.5, u_in = U_val)
        y_ss = steady_state(ll, ll.y, [ll.x => 0.0])
        @test isapprox(y_ss, K_val * U_val; rtol = 1e-5)
    end

    @testset "T1=0 degenerates to pure lag" begin
        K_val = 1.0; T2_val = 1.0; U_val = 1.0
        # LeadLag with T1=0 → G(s) = K/(1+T2·s), same as FirstOrderLag
        @named ll   = LeadLag(K = K_val, T1 = 0.0, T2 = T2_val, u_in = U_val)
        @named lag  = FirstOrderLag(K = K_val, T = T2_val, u_in = U_val)
        ssys_ll  = structural_simplify(ll)
        ssys_lag = structural_simplify(lag)
        prob_ll  = ODEProblem(ssys_ll,  [ll.x  => 0.0], (0.0, 8.0))
        prob_lag = ODEProblem(ssys_lag, [lag.x => 0.0], (0.0, 8.0))
        sol_ll   = solve(prob_ll,  Tsit5(); reltol = 1e-10, abstol = 1e-10)
        sol_lag  = solve(prob_lag, Tsit5(); reltol = 1e-10, abstol = 1e-10)

        t_eval = range(0.1, 8.0; length = 100)
        y_ll   = sol_ll(t_eval;  idxs = ll.y).u
        y_lag  = sol_lag(t_eval; idxs = lag.y).u
        @test _rmse(y_ll, y_lag) < 1e-6
    end
end


# ================================================================== #
#  3. WashoutFilter                                                    #
# ================================================================== #
@testset "WashoutFilter" begin

    @testset "construction" begin
        @named wo = WashoutFilter(K = 1.0, T_w = 5.0, u_in = 1.0)
        @test wo isa ODESystem
        ssys = structural_simplify(wo)
        @test length(unknowns(ssys)) == 1
    end

    @testset "DC gain = 0 (steady-state washout)" begin
        # For constant input, y_ss = 0 regardless of K or u_in
        @named wo = WashoutFilter(K = 3.0, T_w = 2.0, u_in = 5.0)
        y_ss = steady_state(wo, wo.y, [wo.x => 0.0])
        @test abs(y_ss) < 1e-6
    end

    @testset "transient peak at t→0+" begin
        # By the initial value theorem, y(0+) = K * u_in for a step from 0
        K_val = 2.0; U_val = 1.0; T_w_val = 1.0
        @named wo = WashoutFilter(K = K_val, T_w = T_w_val, u_in = U_val)
        ssys = structural_simplify(wo)
        prob = ODEProblem(ssys, [wo.x => 0.0], (0.0, 20.0))
        sol  = solve(prob, Tsit5(); reltol = 1e-10, abstol = 1e-10)
        # Very early time (before filter has responded significantly)
        y_early = sol(0.001; idxs = wo.y)
        # Should be close to K * u_in = 2.0
        @test isapprox(y_early, K_val * U_val; rtol = 0.01)
    end
end


# ================================================================== #
#  4. SecondOrderOscillator                                           #
# ================================================================== #
@testset "SecondOrderOscillator" begin

    @testset "construction and state count" begin
        @named osc = SecondOrderOscillator(K = 1.0, omega_n = 2.0, zeta = 0.7, u_in = 1.0)
        @test osc isa ODESystem
        ssys = structural_simplify(osc)
        @test length(unknowns(ssys)) == 2   # x1, x2
    end

    @testset "DC steady state = K" begin
        K_val = 1.5; U_val = 0.8
        @named osc = SecondOrderOscillator(K = K_val, omega_n = 1.0, zeta = 0.8, u_in = U_val)
        x1_ss = steady_state(osc, osc.x1, [osc.x1 => 0.0, osc.x2 => 0.0])
        @test isapprox(x1_ss, K_val * U_val; rtol = 1e-5)
    end

    @testset "critically damped (zeta=1): no oscillation" begin
        @named osc = SecondOrderOscillator(K = 1.0, omega_n = 2.0, zeta = 1.0, u_in = 1.0)
        ssys = structural_simplify(osc)
        prob = ODEProblem(ssys, [osc.x1 => 0.0, osc.x2 => 0.0], (0.0, 10.0))
        sol  = solve(prob, Tsit5(); reltol = 1e-10, abstol = 1e-10)
        @test SciMLBase.successful_retcode(sol.retcode)
        # Monotone response: x1 should be non-decreasing
        x1_vals = sol[osc.x1]
        @test all(diff(x1_vals) .>= -1e-8)
    end
end


# ================================================================== #
#  5. TwoPoleFilter                                                   #
# ================================================================== #
@testset "TwoPoleFilter" begin

    @testset "construction" begin
        @named tp = TwoPoleFilter(K = 1.0, T1 = 1.0, T2 = 0.5, u_in = 1.0)
        @test tp isa ODESystem
        ssys = structural_simplify(tp)
        @test length(unknowns(ssys)) == 2   # x1, x2
    end

    @testset "DC steady state = K" begin
        K_val = 2.0; U_val = 0.6
        @named tp = TwoPoleFilter(K = K_val, T1 = 1.0, T2 = 0.5, u_in = U_val)
        x2_ss = steady_state(tp, tp.x2, [tp.x1 => 0.0, tp.x2 => 0.0])
        @test isapprox(x2_ss, K_val * U_val; rtol = 1e-5)
    end
end


# ================================================================== #
#  6. SwingEquation                                                   #
# ================================================================== #
@testset "SwingEquation" begin

    @testset "construction: 2 states" begin
        @named sw = SwingEquation(H = 5.0, D_damp = 0.1, P_m = 1.0, P_e = 0.0)
        @test sw isa ODESystem
        ssys = structural_simplify(sw)
        @test length(unknowns(ssys)) == 2   # omega, delta
    end

    @testset "equilibrium (P_m = P_e, D_damp > 0): omega → 0" begin
        # At P_m = P_e = 1.0 and D_damp > 0, if omega starts at 0 it stays at 0
        @named sw = SwingEquation(H = 5.0, D_damp = 2.0, P_m = 1.0, P_e = 1.0)
        omega_ss = steady_state(sw, sw.omega, [sw.omega => 0.0, sw.delta => 0.0])
        @test abs(omega_ss) < 1e-8
    end

    @testset "acceleration: P_m > P_e → omega increases" begin
        # Net power > 0 → rotor accelerates
        @named sw = SwingEquation(H = 5.0, D_damp = 0.0, P_m = 1.0, P_e = 0.5)
        ssys = structural_simplify(sw)
        prob = ODEProblem(ssys, [sw.omega => 0.0, sw.delta => 0.0], (0.0, 1.0))
        sol  = solve(prob, Tsit5(); reltol = 1e-10, abstol = 1e-10)
        omega_final = sol[sw.omega][end]
        @test omega_final > 0.0  # machine has accelerated
    end

    @testset "damped settling: D_damp > 0 with net torque" begin
        # P_m ≠ P_e but D_damp high → omega settles to (P_m-P_e)/D_damp
        H_val = 5.0; D_val = 5.0; Pm = 0.5; Pe = 0.0
        @named sw = SwingEquation(H = H_val, D_damp = D_val, P_m = Pm, P_e = Pe)
        omega_ss = steady_state(sw, sw.omega, [sw.omega => 0.0, sw.delta => 0.0])
        omega_expected = Pm / D_val   # (P_m - P_e) / D at steady state
        @test isapprox(omega_ss, omega_expected; rtol = 1e-4)
    end
end


# ================================================================== #
#  7. SwingEquationSMIB                                               #
# ================================================================== #
@testset "SwingEquationSMIB" begin

    @testset "construction: 2 states + 1 observed" begin
        @named smib = SwingEquationSMIB()
        @test smib isa ODESystem
        ssys = structural_simplify(smib)
        @test length(unknowns(ssys)) == 2    # omega, delta
        @test length(observed(ssys)) >= 1    # P_e is observed
    end

    @testset "equilibrium angle helper" begin
        δ0 = smib_equilibrium_angle(0.8, 1.05, 1.0, 0.3)
        # Should be arcsin(0.8 * 0.3 / (1.05 * 1.0)) ≈ arcsin(0.2286) ≈ 13.2°
        @test isapprox(δ0, asin(0.8 * 0.3 / (1.05 * 1.0)); rtol = 1e-10)
    end

    @testset "equilibrium angle: above stability limit returns NaN" begin
        # P_m > E'V/X'  → exceeds stability limit
        δ_bad = smib_equilibrium_angle(10.0, 1.0, 1.0, 0.3)
        @test isnan(δ_bad)
    end

    @testset "equilibrium: P_e = P_m at correct initial angle" begin
        E_p = 1.05; V = 1.0; X = 0.3; Pm = 0.8
        δ0  = smib_equilibrium_angle(Pm, E_p, V, X)
        # D_damp=50 gives ζ≈0.24 (ωₙ≈10.3 rad/s); settling time ≈ 1.8s.
        # D_damp=0.5 gives ζ≈0.002 — takes >200s to settle — not suitable for a quick test.
        @named smib = SwingEquationSMIB(
            H=5.0, D_damp=50.0, P_m=Pm, E_prime=E_p, V_inf=V, X_d_prime=X
        )
        ssys = structural_simplify(smib)
        prob = ODEProblem(ssys, [smib.omega => 0.0, smib.delta => δ0], (0.0, 20.0))
        sol  = solve(prob, Tsit5(); reltol = 1e-10, abstol = 1e-10)
        omega_end = sol[smib.omega][end]
        @test abs(omega_end) < 1e-6
    end
end


# ================================================================== #
#  8. DroopGovernor                                                   #
# ================================================================== #
@testset "DroopGovernor" begin

    @testset "construction" begin
        @named gov = DroopGovernor(R = 0.05, T_g = 0.2, P_ref = 1.0, omega = 0.0)
        @test gov isa ODESystem
        ssys = structural_simplify(gov)
        @test length(unknowns(ssys)) == 1
    end

    @testset "steady state: omega=0 → P_m = P_ref" begin
        P_ref_val = 0.9
        @named gov = DroopGovernor(R = 0.05, T_g = 0.2, P_ref = P_ref_val, omega = 0.0)
        P_m_ss = steady_state(gov, gov.P_m, [gov.x => P_ref_val])
        @test isapprox(P_m_ss, P_ref_val; rtol = 1e-6)
    end

    @testset "droop response: omega > 0 → P_m decreases" begin
        R_val = 0.05; P_ref_val = 1.0
        omega_dev = 0.01   # 1% speed increase
        @named gov = DroopGovernor(R = R_val, T_g = 0.2, P_ref = P_ref_val,
                                    omega = omega_dev)
        P_m_ss = steady_state(gov, gov.P_m, [gov.x => P_ref_val])
        # P_m_ss = P_ref - omega/R = 1.0 - 0.01/0.05 = 0.8
        P_m_expected = P_ref_val - omega_dev / R_val
        @test isapprox(P_m_ss, P_m_expected; rtol = 1e-5)
    end
end


# ================================================================== #
#  9. Parameter structs (core)                                        #
# ================================================================== #
@testset "Parameter structs" begin
    sw_p = SwingParameters(H = 6.0, D = 0.2)
    @test sw_p.H == 6.0 && sw_p.D == 0.2

    ht_p = HydroTurbineParameters(T_w = 1.5)
    @test ht_p.T_w == 1.5

    @test water_starting_time(500.0, 30.0, 300.0, 3.14) isa Float64
end
