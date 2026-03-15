#!/usr/bin/env julia
# ============================================================
# scripts/format.jl
# Format all Julia source files using JuliaFormatter.jl.
# Requires JuliaFormatter in the dev environment (not in Project.toml).
#
# Usage:
#   julia scripts/format.jl
#   julia scripts/format.jl --check   # Check only, no modification
# ============================================================

using Pkg

# Add JuliaFormatter temporarily if not available
try
    using JuliaFormatter
catch
    Pkg.add("JuliaFormatter")
    using JuliaFormatter
end

root = dirname(dirname(@__FILE__))
check_only = "--check" in ARGS

@info "$(check_only ? "Checking" : "Formatting") Julia files in $root"

dirs_to_format = [
    joinpath(root, "src"),
    joinpath(root, "test"),
    joinpath(root, "examples"),
    joinpath(root, "scripts"),
    joinpath(root, "ext"),
]

style_options = (
    indent = 4,
    margin = 92,
    always_use_return = true,
    whitespace_typedefs = false,
    whitespace_ops_in_indices = true,
)

all_ok = true
for dir in dirs_to_format
    if isdir(dir)
        ok = format(dir; check=check_only, style_options...)
        global all_ok = all_ok && ok
        @info "$(ok ? "OK" : "NEEDS FORMATTING"): $dir"
    end
end

if check_only && !all_ok
    @error "Some files are not formatted. Run `julia scripts/format.jl` to fix."
    exit(1)
end

@info "Format $(check_only ? "check" : "pass") complete."
