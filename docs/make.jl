using Documenter
using PowerSystemMultiphysics

makedocs(
    sitename = "PowerSystemMultiphysics.jl",
    authors  = "Research Team",
    modules  = [PowerSystemMultiphysics],
    format   = Documenter.HTML(
        prettyurls = get(ENV, "CI", nothing) == "true",
        canonical  = "https://your-org.github.io/PowerSystemMultiphysics.jl/stable/",
    ),
    pages = [
        "Home"        => "index.md",
        "Theory"      => "theory.md",
        "API"         => "api.md",
        "Examples"    => "examples.md",
        "Benchmarks"  => "benchmarks.md",
        "Literature"  => "literature.md",
    ],
    warnonly = true,  # Don't fail on missing docstrings during early development
)

# Uncomment when deploying from CI:
# deploydocs(
#     repo = "github.com/your-org/PowerSystemMultiphysics.jl.git",
#     devbranch = "main",
# )
