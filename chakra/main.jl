using Pkg

println("It could be you still need to do `Pkg.instantiate()`")

Pkg.activate(".")

include("Chakra-Demo.jl")
