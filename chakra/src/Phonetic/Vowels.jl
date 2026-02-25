module Vowels
    # >>>>>>>>>>   IMPORTS   <<<<<<<<<<
    using DataFrames
    using CSV
    using Chakra

    include("../components/Ids.jl")
    include("../components/Constituents.jl")
    include("./Phonemes.jl")

    using Phonemes
    # >>>>>>>>>> END IMPORTS <<<<<<<<<<

    # >>>>>>>>>>   OPERATIONS   <<<<<<<<<<
    # TODO: Look to what ops to add here as well.
    function findVowelsByIds(ids::Vector{ConstituentId}, dataset::ConstituentHierarchy)
        return VowelCollection(ids, dataset)
    end

    Chakra.fnd(x::VowelId, m::ConstituentHierarchy) = begin
        i = findall(==(x.value),m.__data__.data.id)
        
        isempty(i) ? none : Constituents.Vowel(m.__data__.data[i[1],:])
    end
    # >>>>>>>>>> END OPERATIONS <<<<<<<<<<
end
