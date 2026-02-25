module Stresses
    # >>>>>>>>>>   IMPORTS   <<<<<<<<<<
    using DataFrames
    using CSV
    using Chakra

    include("../components/Ids.jl")
    include("../components/Constituents.jl")
    include("../Syllabic/Sylables.jl")

    using Sylables
    # >>>>>>>>>> END IMPORTS <<<<<<<<<<

    # >>>>>>>>>>   OPERATIONS   <<<<<<<<<<
    # TODO: Look to what ops to add here as well.
    function findStressByIds(ids::Vector{ConstituentId}, dataset::ConstituentHierarchy)
        return SylableCollection(ids, dataset)
    end

    Chakra.fnd(x::StressId, m::Module) = begin
        i = findall(==(x.value),m.__data__.data.id)
        
        isempty(i) ? none : Stress(m.__data__.data[i[1],:])
    end
    # >>>>>>>>>> END OPERATIONS <<<<<<<<<<
end
