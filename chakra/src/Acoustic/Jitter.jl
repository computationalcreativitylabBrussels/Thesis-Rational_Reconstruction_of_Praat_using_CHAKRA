module Jittes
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
    function findJitterByIds(ids::Vector{ConstituentId}, dataset::ConstituentHierarchy)
        return JitterCollection(ids, dataset)
    end

    Chakra.fnd(x::JitterId, m::Module) = begin
        i = findall(==(x.value),m.__data__.data.id)
        
        isempty(i) ? none : Jitter(m.__data__.data[i[1],:])
    end
    # >>>>>>>>>> END OPERATIONS <<<<<<<<<<
end
