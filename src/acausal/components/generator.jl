# ============================================================
# file: src/acausal/components/generator.jl
# purpose: Acausal rotational mechanical components and classical generator.
# milestone: M5
#
# Part A: Rotational mechanical building blocks
# -----------------------------------------------
# These are the fundamental lumped-parameter components for shaft dynamics:
#   RotationalGround    — fixed reference (φ = 0)
#   RotationalInertia   — rotating mass (J · dω/dt = Στau)
#   RotationalDamper    — viscous friction (τ = b · Δω)
#   RotationalSpring    — torsional stiffness (τ = k · Δφ)
#   ConstantTorque      — imposed torque source
#
# Part B: Classical synchronous generator
#   ClassicalGenerator  — classical two-state model (δ, ω)
#                         with RotationalPort shaft interface
#
# All components use RotationalPort (phi, tau) connectors.
# ============================================================

# ------------------------------------------------------------------ #
#  RotationalGround — fixed reference                                 #
# ------------------------------------------------------------------ #
"""
    RotationalGround

Fixed rotational reference: φ = 0 at all times.

Equivalent to Modelica's `Rotational.Fixed` component.

**Port**
- `flange :: RotationalPort`

**Equation**: `flange.phi = 0`

**Use** Connect one end of every shaft chain to a RotationalGround
to provide a reference frame for absolute angles.
"""
@mtkmodel RotationalGround begin
    @components begin
        flange = RotationalPort()
    end
    @equations begin
        flange.phi ~ 0
    end
end


# ------------------------------------------------------------------ #
#  RotationalInertia — rotating mass                                  #
# ------------------------------------------------------------------ #
"""
    RotationalInertia

Rotating rigid body with moment of inertia J.

**State equations**
```
dω/dt = (tau_a + tau_b) / J       (Newton's 2nd law for rotation)
dφ/dt = ω                         (kinematic constraint)
```

**Parameters**
- `J` : Moment of inertia [kg·m²]  (default 1.0)

**Ports**
- `flange_a :: RotationalPort` — positive torque direction
- `flange_b :: RotationalPort` — negative torque direction

**States**
- `phi(t)` : Absolute angular position [rad]
- `w(t)`   : Angular velocity [rad/s]

**Initialization** Typical: `phi => 0.0, w => 0.0` (at rest).
For a machine running at synchronous speed: `w => omega_0`.
"""
@mtkmodel RotationalInertia begin
    @parameters begin
        J = 1.0, [description = "Moment of inertia [kg·m²]"]
    end
    @variables begin
        phi(t) = 0.0, [description = "Absolute angular position [rad]"]
        w(t)   = 0.0, [description = "Angular velocity [rad/s]"]
    end
    @components begin
        flange_a = RotationalPort()
        flange_b = RotationalPort()
    end
    @equations begin
        # Both flanges are rigidly connected to the same body
        flange_a.phi ~ phi
        flange_b.phi ~ phi
        # Kinematic: angular velocity is derivative of angle
        D(phi) ~ w
        # Dynamics: Newton's 2nd law (sum of torques from both flanges)
        J * D(w) ~ flange_a.tau + flange_b.tau
    end
end


# ------------------------------------------------------------------ #
#  RotationalDamper — viscous friction                                #
# ------------------------------------------------------------------ #
"""
    RotationalDamper

Viscous rotational damper (linear friction).

**Equation**
```
tau = b · (dφ_a/dt − dφ_b/dt) = b · (ω_a − ω_b)
```

The damper exerts equal and opposite torques at its two flanges.

**Parameters**
- `b` : Viscous damping coefficient [N·m·s/rad]  (default 0.5)

**Ports**
- `flange_a :: RotationalPort`
- `flange_b :: RotationalPort`

**States** None directly (algebraic given connected inertia velocities).

**Note** In MTK 9, `D(flange_a.phi)` is evaluated symbolically.
After `structural_simplify`, the damper equation reduces to an algebraic
constraint on the derivatives of the connected inertia angles.
"""
@mtkmodel RotationalDamper begin
    @parameters begin
        b = 0.5, [description = "Viscous damping coefficient [N·m·s/rad]"]
    end
    @variables begin
        phi_rel(t), [description = "Relative angle flange_a - flange_b [rad]"]
        w_rel(t),   [description = "Relative angular velocity [rad/s]"]
        tau(t),            [description = "Damping torque [N·m] (algebraic)"]
    end
    @components begin
        flange_a = RotationalPort()
        flange_b = RotationalPort()
    end
    @equations begin
        # Relative kinematics
        phi_rel    ~ flange_a.phi - flange_b.phi
        D(phi_rel) ~ w_rel
        # Constitutive law: viscous friction
        tau        ~ b * w_rel
        # Torque balance (Newton's 3rd law)
        flange_a.tau ~  tau
        flange_b.tau ~ -tau
    end
end


# ------------------------------------------------------------------ #
#  RotationalSpring — torsional spring                                #
# ------------------------------------------------------------------ #
"""
    RotationalSpring

Linear torsional spring (no damping, no inertia).

**Equation**
```
tau = k · (φ_a − φ_b)
```

**Parameters**
- `k` : Torsional spring stiffness [N·m/rad]  (default 10.0)

**Ports**
- `flange_a :: RotationalPort`
- `flange_b :: RotationalPort`

**Use** Model shaft torsional modes (sub-synchronous resonance),
turbine-generator coupling, or stiffness of flexible couplings.
"""
@mtkmodel RotationalSpring begin
    @parameters begin
        k = 10.0, [description = "Torsional stiffness [N·m/rad]"]
    end
    @variables begin
        phi_rel(t), [description = "Relative angle [rad]"]
        tau(t),            [description = "Spring torque [N·m] (algebraic)"]
    end
    @components begin
        flange_a = RotationalPort()
        flange_b = RotationalPort()
    end
    @equations begin
        phi_rel      ~ flange_a.phi - flange_b.phi
        tau          ~ k * phi_rel
        flange_a.tau ~  tau
        flange_b.tau ~ -tau
    end
end


# ------------------------------------------------------------------ #
#  ConstantTorque — torque source                                     #
# ------------------------------------------------------------------ #
"""
    ConstantTorque

Ideal torque source: applies a constant torque at `flange`.

**Parameters**
- `tau_const` : Applied torque [N·m]  (default 1.0, positive = driving)

**Port**
- `flange :: RotationalPort`

**Equation**: `flange.tau = -tau_const`

The negative sign matches acausal flow-port convention: a positive
`tau_const` drives the connected shaft in the positive direction.

**Use** Driving torque for an inertia-damper chain, mechanical power input
to a rotational machine, or as a linearization point for governor analysis.
"""
@mtkmodel ConstantTorque begin
    @parameters begin
        tau_const = 1.0, [description = "Applied constant torque [N·m]"]
    end
    @components begin
        flange = RotationalPort()
    end
    @equations begin
        flange.tau ~ -tau_const
    end
end


# ------------------------------------------------------------------ #
#  ClassicalGenerator — rotational + electrical                       #
# ------------------------------------------------------------------ #
"""
    ClassicalGenerator

Classical synchronous generator model with RotationalPort shaft interface.

Connects the rotational shaft (mechanical power input) to a BusPin
electrical terminal.  Uses the classical (constant flux, 2nd-order) model.

**State equations**
```
dδ/dt = ω₀ · Δω
(2H) · dΔω/dt = P_m − P_e − D_damp · Δω
P_e = (E' · V_inf / X_d') · sin(δ − θ_inf)
P_m = shaft.tau · ω₀ · (1 + Δω) / P_base
```

**Parameters**
- `H`         : Inertia constant [s]
- `D_damp`    : Damping [pu]
- `E_prime`   : Internal voltage behind X_d' [pu]
- `X_d_prime` : d-axis transient reactance [pu]
- `omega_0`   : Synchronous speed [rad/s]
- `P_base`    : Machine MVA base [W]  (used for torque-to-power conversion)

**Ports**
- `shaft    :: RotationalPort` — mechanical power from turbine
- `terminal :: BusPin`        — electrical power to network

**States**
- `delta(t)` : Rotor angle [rad]
- `omega(t)` : Speed deviation [pu]

**Torque convention** shaft.tau is in N·m.  The conversion is:
```
P_m [pu] = shaft.tau [N·m] · ω_actual [rad/s] / P_base [W]
         = shaft.tau · ω₀ · (1 + Δω) / P_base
```
At synchronous speed (Δω = 0): `P_m ≈ shaft.tau · ω₀ / P_base`.

**Research gap** G2: This classical model is often used in causal (ODE)
formulations without connector interfaces.  The acausal version here exposes
the shaft torque port, enabling plug-and-play turbine coupling (M5→M7).
"""
@mtkmodel ClassicalGenerator begin
    @parameters begin
        H         = 5.0,   [description = "Inertia constant [s]"]
        D_damp    = 0.1,   [description = "Damping coefficient [pu]"]
        E_prime   = 1.05,  [description = "Internal voltage [pu]"]
        X_d_prime = 0.3,   [description = "d-axis transient reactance [pu]"]
        omega_0   = 314.159265358979, [description = "Synchronous speed [rad/s]"]
        P_base    = 100e6, [description = "Machine base power [W]"]
    end
    @variables begin
        delta(t) = 0.0, [description = "Rotor angle [rad]"]
        omega(t) = 0.0, [description = "Speed deviation [pu]"]
        P_e(t),          [description = "Electrical power [pu] (algebraic)"]
        P_m(t),          [description = "Mechanical power [pu] (from shaft)"]
    end
    @components begin
        shaft    = RotationalPort()
        terminal = BusPin()
    end
    @equations begin
        # Mechanical power: torque × actual angular speed, normalised by P_base
        P_m  ~ shaft.tau * omega_0 * (1 + omega) / P_base
        # Electrical power (SMIB formula — V_inf from bus terminal)
        P_e  ~ (E_prime * terminal.Vmag / X_d_prime) * sin(delta - terminal.theta)
        # Swing equations
        D(omega) ~ (P_m - P_e - D_damp * omega) / (2 * H)
        D(delta) ~ omega_0 * omega
        # Electrical power injection at terminal
        terminal.P_inj ~ -P_e   # power flows out of generator into network
        terminal.Q_inj ~ 0.0    # simplified: reactive power not modelled here
        # Shaft kinematics: phi tracks rotor angle
        shaft.phi ~ delta
    end
end
