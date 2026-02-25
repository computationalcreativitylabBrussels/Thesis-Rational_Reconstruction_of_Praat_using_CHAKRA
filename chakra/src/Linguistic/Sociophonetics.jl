module Sociophonetics
    # >>>>>>>>>>   IMPORTS   <<<<<<<<<<
    using DataFrames
    using CSV
    using Chakra

    include("../components/Ids.jl")
    include("../components/Constituents.jl")
    include("./Words.jl")

    using Words
    # >>>>>>>>>> END IMPORTS <<<<<<<<<<

    # >>>>>>>>>>   OPERATIONS   <<<<<<<<<<
    # TODO: Look to what ops to add here as well.
    function findSociophoneticByIds(ids::Vector{ConstituentId}, dataset::ConstituentHierarchy)
        return SentenceCollection(ids, dataset)
    end

    Chakra.fnd(x::SociophoneticsId, m::Module) = begin
        i = findall(==(x.value),m.__data__.data.id)
        
        isempty(i) ? none : Sociophonetic(m.__data__.data[i[1],:])
    end
    # >>>>>>>>>> END OPERATIONS <<<<<<<<<<
end
