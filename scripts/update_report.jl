#!/usr/bin/env julia
# ============================================================
# scripts/update_report.jl
# Copy generated outputs (figures, tables) to the paper/ directory
# so that LaTeX can include them. Updates paper/notes/milestone_log.md
# with the current timestamp and list of copied files.
#
# Usage:
#   julia --project scripts/update_report.jl
# ============================================================

using Dates

root = dirname(dirname(@__FILE__))
figures_src = joinpath(root, "results", "figures")
figures_dst = joinpath(root, "paper", "figures")
mkpath(figures_dst)

tables_src  = joinpath(root, "results", "tables")
tables_dst  = joinpath(root, "paper", "tables")
mkpath(tables_dst)

copied_files = String[]

for (src_dir, dst_dir) in [(figures_src, figures_dst), (tables_src, tables_dst)]
    if isdir(src_dir)
        for f in readdir(src_dir)
            if any(endswith(f, ext) for ext in [".pdf", ".svg", ".png", ".csv"])
                cp(joinpath(src_dir, f), joinpath(dst_dir, f); force=true)
                push!(copied_files, joinpath(dst_dir, f))
            end
        end
    end
end

@info "Copied $(length(copied_files)) file(s) to paper/"

# Update milestone log
log_path = joinpath(root, "paper", "notes", "milestone_log.md")
if isfile(log_path)
    open(log_path, "a") do io
        println(io, "\n## Report Updated: $(Dates.now())")
        println(io, "Files copied to paper/:")
        for f in copied_files
            println(io, "  - $f")
        end
    end
end
