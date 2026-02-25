module Sylables
    # >>>>>>>>>>   IMPORTS   <<<<<<<<<<
    using DataFrames
    using CSV
    using Chakra

    include("../components/Ids.jl")
    include("../components/Constituents.jl")
    include("../Phonetic/Phonemes.jl")

    using Phonemes
    using Constituents
    # >>>>>>>>>> END IMPORTS <<<<<<<<<<

    # >>>>>>>>>>   OPERATIONS   <<<<<<<<<<
    # TODO: Look to what ops to add here as well.
    function findSyllbleByIds(ids::Vector{ConstituentId}, dataset::ConstituentHierarchy)
        return SylableCollection(ids, dataset)
    end

    Chakra.fnd(x::SyllableId, m::Module) = begin
        i = findall(==(x.value),m.__data__.data.id)
        
        isempty(i) ? none : Constituents.Sylable(m.__data__.data[i[1],:])
    end
    # >>>>>>>>>> END OPERATIONS <<<<<<<<<<
end
