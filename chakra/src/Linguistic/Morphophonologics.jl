module Morphophonologics
    # >>>>>>>>>>   IMPORTS   <<<<<<<<<<
    using DataFrames
    using CSV
    using Chakra

    include("../components/Ids.jl")
    include("../components/Constituents.jl")
    include("../Resonances.jl")

    using Resonances
    # >>>>>>>>>> END IMPORTS <<<<<<<<<<

    # >>>>>>>>>>   OPERATIONS   <<<<<<<<<<
    # TODO: Look to what ops to add here as well.
    function findMorphophonemicByIds(ids::Vector{ConstituentId}, dataset::ConstituentHierarchy)
        return MorphophonologicCollection(ids, dataset)
    end

    Chakra.fnd(x::MorphophonologicsId, m::Module) = begin
        i = findall(==(x.value),m.__data__.data.id)
        
        isempty(i) ? none : Morphophonologic(m.__data__.data[i[1],:])
    end
    # >>>>>>>>>> END OPERATIONS <<<<<<<<<<
end
