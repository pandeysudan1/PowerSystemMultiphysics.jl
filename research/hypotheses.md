# Testable Hypotheses

The following hypotheses are stated in a falsifiable form and will be tested through implementation and simulation within the package.

---

**H1 — Acausal composability**: Acausal (port-based) implementations of multi-domain components (hydraulic + rotational + electrical) require fewer manual interface equations than equivalent causal (signal-flow) implementations when composed into system-level models, as measured by the number of user-written equations and the structural index of the resulting DAE before simplification.

*Test*: Implement SMIB-hydro in both causal and acausal forms, count equations, and compare DAE index after `structural_simplify`.

---

**H2 — Initialization convergence**: A sequential initialization strategy (hydraulic → mechanical → electrical) converges to a consistent steady state in fewer Newton iterations than a simultaneous (monolithic) initialization for hydro-plant models with more than 5 states, when implemented using MTK's `initialization_system`.

*Test*: Compare iteration counts and success rates for both strategies on a range of hydro plant configurations (simple pipe model to full penstock).

---

**H3 — PDE stability under MOL discretization**: Water hammer models discretized via the method of lines (MOL) with N ≥ 20 spatial grid points produce pressure transient trajectories that are within 5% of the method-of-characteristics reference solution for standard reservoir-pipe-valve scenarios, at a computational cost no more than 4× higher.

*Test*: Compare MOL and MOC solutions for B4 benchmark case across N ∈ {10, 20, 50, 100}.

---

**H4 — Linearization accuracy**: The linearized (transfer function) representation of a hydro governor loop obtained via MTK `linearize()` at a specified operating point matches the gain and phase frequency response of the full nonlinear model to within 3 dB and 15° over the frequency range [0.01, 10] rad/s, for small-signal perturbations (≤ 5% of nominal).

*Test*: Compare Bode plots from MTK linearization against numerical frequency sweep on the nonlinear model.

---

**H5 — Benchmark reproducibility**: All benchmark cases (B1–B6) can be reproduced by an independent user with a fresh Julia environment using only the pinned `Manifest.toml` and the `scripts/bootstrap.jl` script, achieving results within numerical solver tolerance of the original reported values.

*Test*: Run full benchmark suite in a clean environment and compare against stored reference results.
