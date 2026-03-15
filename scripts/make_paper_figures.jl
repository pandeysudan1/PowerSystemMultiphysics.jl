#!/usr/bin/env julia
# ============================================================
# scripts/make_paper_figures.jl
# Generate all figures for the journal paper.
# Runs the relevant example scripts and saves PDF/SVG outputs
# to results/figures/.
#
# Usage:
#   julia --project scripts/make_paper_figures.jl
# ============================================================

using Pkg
Pkg.activate(dirname(dirname(@__FILE__)))

using Plots
pgfplotsx()  # Use PGFPlotsX backend for publication-quality PDF output

root = dirname(dirname(@__FILE__))
figures_dir = joinpath(root, "results", "figures")
mkpath(figures_dir)

@info "Generating paper figures → $figures_dir"

# Figure list (populated as models are implemented in M4-M5):
figure_scripts = [
    # ("fig_01_taxonomy.jl", "fig_01_taxonomy.pdf"),
    # ("fig_02_swing_response.jl", "fig_02_swing_response.pdf"),
    # ("fig_03_hydro_step.jl", "fig_03_hydro_step.pdf"),
    # ("fig_04_waterhammer.jl", "fig_04_waterhammer.pdf"),
    # ("fig_05_bode_governor.jl", "fig_05_bode_governor.pdf"),
    # ("fig_06_smib_hydro_transient.jl", "fig_06_smib_hydro_transient.pdf"),
]

if isempty(figure_scripts)
    @warn "No figure scripts defined yet (M4-M9 TODO)."
end

for (script, outfile) in figure_scripts
    @info "Generating $outfile"
    # include script, which should call savefig(joinpath(figures_dir, outfile))
end

@info "Figure generation complete."
