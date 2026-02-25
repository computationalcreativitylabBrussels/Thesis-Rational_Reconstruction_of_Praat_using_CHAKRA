# An abstract type to filter resonances
abstract type ResonanceSet end
abstract type PairSet <: ResonanceSet end 
abstract type SliceSet <: PairSet end
abstract type PhonemeSet <: PairSet end
abstract type SyllableSet <: PhonemeSet end
abstract type WordSet <: SyllableSet end
abstract type SentenceSet <: WordSet end
abstract type DRSSet end
abstract type HarmonicSet end
abstract type FundamentalSet end

# >>>>>>>>>>   CONSTITUENTS   <<<<<<<<<<
# Definition Constituents
struct Resonance <: Constituent
    data::DataFrameRow                                                                   # TODO: instead of row: just id
end

struct Pair <: ResonanceSet
    pairId::PairId
    resonances:: DataFrame
    

    Pair(pairId::PairId, dataset::PAIRHierarchy) = begin
        """
        `Pair` is a combination between resonances with same frequency, but opposite phase.

        # Arguments

        - pairId:   The id of the pair.
        - dataset:  The PAIRHierarchy.

        # Returns

        - pair:     The DataFrame containing the pair.
        """

        dataset = filter(:id => o -> o == pairId.value, dataset.data)

        pair = isempty(dataset) ? none : new(pairId, dataset)

        return pair
    end
    Pair(dataset::PAIRHierarchy) = begin
        """
        `Pair` is a combination between resonances with same frequency, but opposite phase.

        # Arguments

        - dataset:            The PAIRHierarchy.

        # Returns

        - pair_constituents:  The DataFrame containing the pair.
        """

        pair_constituents = Pair[]

        for (i, _) in enumerate(eachrow(dataset.data))
            pair = Pair(PairId(i), dataset)

            push!(pair_constituents, pair)
        end

        return pair_constituents
    end
end
# >>>>>>>>>>>>   HARMONIC   <<<<<<<<<<<<
struct Harmonic <: HarmonicSet
    """
    `Harmonic` is a set of resonances mostly groueped by pitch (mostly horizontally) & constrained by slice
    to group overtones.
    This is a subset of HarmonicSet.
    """

    harmonicId::HarmonicId
    resonances::DataFrame

    Harmonic(harmonicId::HarmonicId,dataset::HARMHierarchy) = begin
        """
        `Harmonic` is a set of resonances mostly groueped by pitch (mostly horizontally) & constrained by slice
        to group overtones.

        # Arguments

        - harmonicId:  The id of the harmonic.
        - dataset:     The HARMHierarchy.

        # Returns

        - harmonic:    The DataFrame containing the harmonic.
        """

        df = filter(:harmonic => o -> o == harmonicId.value, dataset.data)
        resonances = df[:id]
    
        return isempty(df) ? none : new(harmonicId, resonances)
    end
    Harmonic(dataset::HARMHierarchy) = begin
        """
        `Harmonic` is a set of resonances mostly groueped by pitch (mostly horizontally) & constrained by slice
        to group overtones.

        # Arguments

        - dataset:                The HARMHierarchy.

        # Returns

        - harmonic_constituents:  The DataFrame containing the harmonic.
        """

        harmonic_consituents = Harmonic[]

        for (i, _) in enumerate(eachrow(dataset.data))
            harmonic = Harmonic(HarmonicId(i), dataset)

            push!(harmonic_consituents, harmonic)
        end

        return harmonic_consituents
    end
end
# >>>>>>>>>>>> END HARMONIC <<<<<<<<<<<<

# >>>>>>>>>>>>   SLICE   <<<<<<<<<<<<
struct Slice <: PairSet
    """
    `Slice` is a slice in the spectogram.
    Is on basis of time.
    """

    sliceId::SliceId
    resonances::DataFrame

    Slice(sliceId::SliceId,dataset::ResonanceHierarchy) = begin
        """
        `Slice` is a slice in the spectogram.
        Is on basis of time.

        # Arguments

        - sliceId:  The id of the slice.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        df = filter(:sliceId => o -> o == sliceId.value, dataset.data)
        pairs = Vector{PairId}

        return isempty(df) ? none : new(sliceId, pairs)
    end
    Slice(dataset::ResonanceHierarchy) = begin
        """
        `Slice` is a slice in the spectogram.
        Is on basis of time.

        # Arguments

        - dataset:             The ResonanceHierarchy.

        # Returns

        - slice_constituents:  The DataFrame containing the slice.
        """

        slice_constituents = Slice[]

        for (i, _) in enumerate(eachrow(dataset.data))
            slice = Slice(SliceId(i), dataset)

            push!(slice_constituents, slice)
        end

        return slice_constituents
    end
end

struct Fundamental <: FundamentalSet
    fundamentalId::FundamentalId
    resonances::DataFrame

    Fundamental(fundamentalId::FundamentalId,dataset::FUNDHierarchy) = begin
        """
        `Fundamental` is a set of pairs that is the fundamental for a slice.

        # Arguments

        - fundamentalId:  The id of the fundamental.
        - dataset:        The FUNDHierarchy.

        # Returns

        - fundamental:    The DataFrame containing the fundamental.
        """

        df = filter(:f0 => o -> o == fundamentalId.value, dataset.data)

        return isempty(df) ? none : new(fundamentalId,df)
    end
    Fundamental(dataset::FUNDHierarchy) = begin
        """
        `Fundamental` is a set of pairs that is the fundamental for a slice.

        # Arguments

        - dataset:                   The FUNDHierarchy.

        # Returns

        - fundamental_constituents:  The DataFrame containing the fundamental.
        """

        fundamental_constituents = Fundamental[]

        for (i, _) in enumerate(eachrow(dataset.data))
            fundamental = Fundamental(FundamentalId(i), dataset)

            push!(fundamental_constituents, fundamental)
        end

        return fundamental_constituents
    end
end

struct SliceSequence <: ResonanceSet
    start::Union{SliceId,Colon}
    finish::Union{SliceId,Colon}
    resonances::DataFrame

    SliceSequence(start::Union{SliceId,Colon}, finish::Union{SliceId,Colon}, dataset::ResonanceHierarchy) = begin
        """
        `SliceSequence` is a set of pairs that is the fundamental for a slice.

        # Arguments

        - start:    The start of the slice sequence.
        - finish:   The finish of the slice sequence.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        if (typeof(start) == SliceId && typeof(finish) == SliceId)
            df = filter(:sliceId => o -> start.value <= o <= finish.value, dataset.data)
        elseif (typeof(start) == SliceId && typeof(finish) == Colon)
            df = filter(:sliceId => o -> start.value <= o, dataset.data)
        elseif (typeof(start) == Colon && typeof(finish) == SliceId)
            df = filter(:sliceId => o -> o <= finish.value, dataset.data)
        end

        return isempty(df) ? none : new(start,finish, df)
    end
end
# >>>>>>>>>>>> END SLICE <<<<<<<<<<<<

# >>>>>>>>>>>>   FREQUENCY   <<<<<<<<<<<<
struct FrequencyBand <: ResonanceSet
    min::Union{Real,Colon}
    max::Union{Real,Colon}
    resonances::DataFrame
    # frequency between [x, y]

    FrequencyBand(min::Union{Real,Colon}, max::Union{Real,Colon}, dataset::ResonanceHierarchy) = begin
        """
        `FrequencyBand` is a set of pairs that is the fundamental for a slice.

        # Arguments

        - min:      The start of the frequency band.
        - max:      The finish of the frequency band.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        if (typeof(max) == Colon)
            df = filter(:frequency => f -> min <= f, dataset.data)
        elseif (typeof(min) == Colon)
            df = filter(:frequency => f -> f < max, dataset.data)
        else
            df = filter(:frequency => f -> min <= f <= max, dataset.data)
        end

        return isempty(df) ? none : new(min, max, df)
    end
    # Filter on pos, neg and 0 frequencies
    FrequencyBand(s::String, dataset::ResonanceHierarchy) = begin
        """
        `FrequencyBand` is a set of pairs that is the fundamental for a slice.

        # Arguments

        - s:        The start of the frequency band.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        if (s == "pos")
            FrequencyBand(0, :, dataset::ResonanceHierarchy)
        elseif (s == "neg")
            FrequencyBand(:, 0, dataset::ResonanceHierarchy)
        elseif (s == "null")
            FrequencyBand(0, 0, dataset::ResonanceHierarchy)
        else
            error("please put in pos/neg/null")
        end
    end
end
# >>>>>>>>>>>> END FREQUENCY <<<<<<<<<<<<


# >>>>>>>>>>>>   ROOTS   <<<<<<<<<<<<
struct DRS <: ResonanceSet
    """
    `DRS` is a set of resonances grouped by slice.
    Multiple DRSs of an audiofile are possible.
    """

    id::DRSId
    resonances::DataFrame

    DRS(id::DRSId, dataset::ResonanceHierarchy) = begin
        """
        `DRS` is a set of resonances grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

        return isempty(df) ? none : new(id, df)
    end
    DRS(dataset::ResonanceHierarchy) = begin
        """
        `DRS` is a set of resonances grouped by slice.

        # Arguments

        - dataset:  The ResonanceHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        drs_constituents = []

        for (index, _) in enumerate(dataset.data)
            resonance = DRS(DRSId(index), dataset)

            push!(drs_constituents, resonance)
        end

        return drs_constituents
    end
end

struct HARM <: HarmonicSet
    """
    `HARM` is a set of harmonics grouped by slice.
    Multiple DRSs of an audiofile are possible.
    """

    id::HARMId
    resonances::DataFrame

    HARM(id::HARMId, dataset::HARMHierarchy) = begin
        """
        `HARM` is a set of harmonics grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The HARMHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

       return isempty(df) ? none : new(id, df)
    end
    HARM(dataset::HARMHierarchy) = begin
        """
        `HARM` is a set of harmonics grouped by slice.

        # Arguments

        - dataset:  The HARMHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        harmonics_constituents = []

        for (index, _) in enumerate(dataset.data)
            harmonic = HARM(HARMId(index), dataset)

            push!(harmonics_constituents, harmonic)
        end

        return harmonics_constituents
    end
end

struct FUND <: FundamentalSet
    """
    `FUND` is a set of fundamentals grouped by slice.
    Multiple FUND of an audiofile are possible.
    """

    id::FUNDId
    resonances::DataFrame

    FUND(id::FUNDId, dataset::FUNDHierarchy) = begin
        """
        `FUND` is a set of fundamentals grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The FUNDHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """
        
        df = filter(:id => o -> o == id.value, dataset.data)

        return isempty(df) ? none : new(id, df)
    end
    FUND(dataset::FUNDHierarchy) = begin
        """
        `FUND` is a set of fundamentals grouped by slice.

        # Arguments

        - dataset:                   The FUNDHierarchy.

        # Returns

        - fundamental_constituents:  The DataFrame containing the slice.
        """

        fundamentals_constituents = []

        for (index, _) in enumerate(dataset.data)
            fundamental = FUND(FUNDId(index), dataset)

            push!(fundamentals_constituents, fundamental)
        end

        return fundamentals_constituents
end


struct REAL <: ResonanceSet
    """
    `REAL` is a set of resonances grouped by slice.
    Multiple DRSs of an audiofile are possible.
    """

    id::REALId                                                                           # multiple DRSs of an audiofile are possible
    resonances::DataFrame

    REAL(id::REALId, dataset::REALHierarchy) = begin
        """
        `REAL` is a set of resonances grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The REALHierarchy.

        # Returns

        - REAL:    The DataFrame containing the slice.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

       return isempty(df) ? none : new(id, df)
    end 
    REAL(dataset::REALHierarchy) = begin
        """
        `REAL` is a set of resonances grouped by slice.

        # Arguments

        - dataset:  The REALHierarchy.

        # Returns

        - real_constituents:    The DataFrame containing the slice.
        """

        real_constituents = []

        for (index, _) in enumerate(dataset.data)
            resonance = REAL(REALId(index), dataset)

            push!(real_constituents, resonance)
        end

        return real_constituents
end
# >>>>>>>>>>>> END ROOTS <<<<<<<<<<<<

# >>>>>>>>>>>>   SENTENCE   <<<<<<<<<<<<
struct Phoneme <: ResonanceSet
    id::PhonemeId
    pairs::DataFrame

    Phoneme(id::PhonemeId, dataset::PHONEMEHierarchy) = begin
        """
        `Phoneme` is a set of phonemes grouped by slice.
        Multiple DRSs of an audiofile are possible.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The PHONEMEHierarchy.

        # Returns

        - slice:    The DataFrame containing the slice.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

        return isempty(df) ? none : new(id, df)
    end
    Phoneme(dataset::PHONEMEHierarchy) = begin
        """
        `Phoneme` is a set of phonemes grouped by slice.
        Multiple DRSs of an audiofile are possible.

        # Arguments

        - dataset:  The PHONEMEHierarchy.

        # Returns

        - phoneme_constituents:    The DataFrame containing the slice.
        """

        phoneme_constituents = []

        for (index, _) in enumerate(dataset.data)
            phoneme = Phoneme(PhonemeId(index), dataset)

            push!(phoneme_constituents, phoneme)
        end

        return phoneme_constituents
    end
end

struct Consonant <: SyllableSet
    id::SyllableId
    Consonants::DataFrame

    Consonant(id::ConsenantId, dataset::ResonanceHierarchy) = begin
        """
        `Consonant` is a set of consonants grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - consonant:    The DataFrame containing the consonant.
        """

        return new(id, dataset.data)
    end
    Consonant(dataset::ResonanceHierarchy) = begin
        """
        `Consonant` is a set of consonants grouped by slice.

        # Arguments

        - dataset:  The ResonanceHierarchy.

        # Returns

        - consonant_constituents:    The DataFrame containing the consonant.
        """

        consonant_constituents = []

        for (index, _) in enumerate(dataset.data)
            consonant = Consonant(ConsenantId(index), dataset)

            push!(consonant_constituents, consonant)
        end

        return consonant_constituents
    end
end

struct Vowel <: PhonemeSet
    id::SyllableId
    vowels::DataFrame

    Vowel(id::VowelId, dataset::ResonanceHierarchy) = begin
        """
        `Vowel` is a set of vowels grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - vowel:    The DataFrame containing the vowel.
        """

        return new(id, dataset.data)
    end 
    Vowel(dataset::ResonanceHierarchy) = begin
        """
        `Vowel` is a set of vowels grouped by slice.

        # Arguments

        - dataset:             The ResonanceHierarchy.

        # Returns

        - vowel_constituents:  The DataFrame containing the vowel.
        """

        vowels_constituents = []

        for (index, _) in enumerate(dataset.data)
            vowel = Vowel(VowelId(index), dataset)

            push!(vowels_constituents, vowel)
        end 

        return vowels_constituents
    end
end

struct Syllable <: PhonemeSet
    id::SyllableId
    phonemes::DataFrame

    Syllable(id::SyllableId, dataset::SYLLABLEHiararchy) = begin
        """
        `Syllable` is a set of phonemes grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The SYLLABLEHiararchy.

        # Returns

        - syllable:    The DataFrame containing the syllable.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

        return isempty(df) ? none : new(id, df)
    end
    Syllable(dataset::SYLLABLEHiararchy) = begin
        """
        `Syllable` is a set of phonemes grouped by slice.

        # Arguments

        - dataset:             The SYLLABLEHiararchy.

        # Returns

        - syllable_constituents:  The DataFrame containing the syllable.
        """

        syllables_constituents = []

        for (index, _) in enumerate(dataset.data)
            syllable = Syllable(SyllableId(index), dataset)

            push!(syllables_constituents, syllable)
        end 

        return syllables_constituents
    end
end

struct Word <: SyllableSet
    id::WordId
    Syllables::DataFrame

    Word(id::WordId, dataset::WORDHierarchy) = begin
        """
        `Word` is a set of phonemes grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The WORDHierarchy.

        # Returns

        - word:    The DataFrame containing the word.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

        return isempty(df) ? none : new(id, df)
    end
    Word(dataset::WORDHierarchy) = begin
        """
        `Word` is a set of phonemes grouped by slice.

        # Arguments

        - dataset:             The WORDHierarchy.

        # Returns

        - word_constituents:  The DataFrame containing the word.
        """

        words_constituents = []

        for (index, _) in enumerate(dataset.data)
            word = Word(WordId(index), dataset)

            push!(words_constituents, word)
        end 

        return words_constituents
    end
end

struct Sentence <: WordSet
    id::SENTId
    words::DataFrame

    Sentence(id::SENTId, dataset::SENTHierarchy) = begin
        """
        `Sentence` is a set of words grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The SENTHierarchy.

        # Returns

        - sentence:    The DataFrame containing the sentence.
        """

        df = filter(:id => o -> o == id.value, dataset.data)

        return isempty(df) ? none : new(id, df)
    end
    Sentence(dataset::SENTHierarchy) = begin
        """
        `Sentence` is a set of words grouped by slice.

        # Arguments

        - dataset:             The SENTHierarchy.

        # Returns

        - sentence_constituents:  The DataFrame containing the sentence.
        """

        sentences_constituents = []

        for (index, _) in enumerate(dataset.data)
            sentence = Sentence(SENTId(index), dataset)

            push!(sentences_constituents, sentence)
        end 

        return sentences_constituents
    end
end

struct Intonation <: SyllableSet
    id::IntonationId
    Syllables::DataFrame

    Intonation(id::IntonationId, dataset::ResonanceHierarchy) = begin
        """
        `Intonation` is a set of phonemes grouped by slice.

        # Arguments

        - id:          The id of the DRS.
        - dataset:     The ResonanceHierarchy.

        # Returns

        - intonation:  The DataFrame containing the intonation.
        """

        return new(id, dataset.data)
    end
    Intonation(dataset::ResonanceHierarchy) = begin
        """
        `Intonation` is a set of phonemes grouped by slice.

        # Arguments

        - dataset:                  The ResonanceHierarchy.

        # Returns

        - intonation_constituents:  The DataFrame containing the intonation.
        """

        intonations_constituents = []

        for (index, _) in enumerate(dataset.data)
            intonation = Intonation(IntonationId(index), dataset)

            push!(intonations_constituents, intonation)
        end 

        return intonations_constituents
    end
end

struct Connect <: SyllableSet
    id::ConnectId
    Syllables::DataFrame

    Connect(id::ConnectId, dataset::ResonanceHierarchy) = begin
        """
        `Connect` is a set of phonemes grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - connect:  The DataFrame containing the connect.
        """

        return new(id, dataset.data)
    end
    Connect(dataset::ResonanceHierarchy) = begin
        """
        `Connect` is a set of phonemes grouped by slice.

        # Arguments

        - dataset:               The ResonanceHierarchy.

        # Returns

        - connect_constituents:  The DataFrame containing the connect.
        """

        connects_constituents = []

        for (index, _) in enumerate(dataset.data)
            connect = Connect(ConnectId(index), dataset)

            push!(connects_constituents, connect)
        end 

        return connects_constituents
    end
end

struct Formant <: ResonanceSet
    id::FormantId
    formants::DataFrame

    Formant(id::FormantId, dataset::ResonanceHierarchy) = begin
        """
        `Formant` is a set of formants grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - formant:  The DataFrame containing the formant.
        """

        return new(id, dataset.data)
    end 
    Formant(dataset::ResonanceHierarchy) = begin
        """
        `Formant` is a set of formants grouped by slice.

        # Arguments

        - dataset:               The ResonanceHierarchy.

        # Returns

        - formant_constituents:  The DataFrame containing the formant.
        """

        formants_constituents = []

        for (index, _) in enumerate(dataset.data)
            formant = Formant(FormantId(index), dataset)

            push!(formants_constituents, formant)
        end 

        return formants_constituents
    end
end

struct HNR <: ResonanceSet
    id::HNRId
    hnr::DataFrame

    HNR(id::HNRId, dataset::ResonanceHierarchy) = begin
        """
        `HNR` is a set of harmonics grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - hnr:      The DataFrame containing the harmonics.
        """

        return new(id, dataset.data)
    end
    HNR(dataset::ResonanceHierarchy) = begin
        """
        `HNR` is a set of harmonics grouped by slice.

        # Arguments

        - dataset:               The ResonanceHierarchy.

        # Returns

        - hnr_constituents:      The DataFrame containing the harmonics.
        """

        hnr_constituents = []

        for (index, _) in enumerate(dataset.data)
            hnr = HNR(HNRId(index), dataset)

            push!(hnr_constituents, hnr)
        end 

        return hnr_constituents
    end
end

struct Intensity <: ResonanceSet
    id::IntensityId
    intensity::DataFrame

    Intensity(id::IntensityId, dataset::ResonanceHierarchy) = begin
        """
        `Intensity` is a set of intensities grouped by slice.

        # Arguments

        - id:         The id of the DRS.
        - dataset:    The ResonanceHierarchy.

        # Returns

        - intensity:  The DataFrame containing the intensities.
        """

        return new(id, dataset.data)
    end
    Intensity(dataset::ResonanceHierarchy) = begin
        """
        `Intensity` is a set of intensities grouped by slice.

        # Arguments

        - dataset:                 The ResonanceHierarchy.

        # Returns

        - intensity_constituents:  The DataFrame containing the intensities.
        """

        intensity_constituents = []

        for (index, _) in enumerate(dataset.data)
            intensity = Intensity(IntensityId(index), dataset)

            push!(intensity_constituents, intensity)
        end 

        return intensity_constituents
    end
end

struct Pitch <: ResonanceSet
    id::PitchId
    pitch::DataFrame

    Pitch(id::PitchId, dataset::ResonanceHierarchy) = begin
        """
        `Pitch` is a set of pitches grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - pitch:    The DataFrame containing the pitches.
        """

        return new(id, dataset.data)
    end
    Pitch(dataset::ResonanceHierarchy) = begin
        """
        `Pitch` is a set of pitches grouped by slice.

        # Arguments

        - dataset:               The ResonanceHierarchy.

        # Returns

        - pitch_constituents:    The DataFrame containing the pitches.
        """

        pitch_constituents = []

        for (index, _) in enumerate(dataset.data)
            pitch = Pitch(PitchId(index), dataset)

            push!(pitch_constituents, pitch)
        end 

        return pitch_constituents
    end
end

struct Shimmer <: ResonanceSet
    id::ShimmerId
    shimmer::DataFrame

    Shimmer(id::ShimmerId, dataset::ResonanceHierarchy) = begin
        """
        `Shimmer` is a set of shimmers grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - shimmer:  The DataFrame containing the shimmers.
        """

        return new(id, dataset.data)
    end
    Shimmer(dataset::ResonanceHierarchy) = begin
        """
        `Shimmer` is a set of shimmers grouped by slice.

        # Arguments

        - dataset:               The ResonanceHierarchy.

        # Returns

        - shimmer_constituents:  The DataFrame containing the shimmers.
        """

        shimmer_constituents = []

        for (index, _) in enumerate(dataset.data)
            shimmer = Shimmer(ShimmerId(index), dataset)

            push!(shimmer_constituents, shimmer)
        end 

        return shimmer_constituents
    end
end

struct Spectogram <: ResonanceSet
    id::SpectogramId
    spectogram::DataFrame

    Spectogram(id::SpectogramId, dataset::ResonanceHierarchy) = begin
        """
        `Spectogram` is a set of spectograms grouped by slice.

        # Arguments

        - id:          The id of the DRS.
        - dataset:     The ResonanceHierarchy.

        # Returns

        - spectogram:  The DataFrame containing the spectograms.
        """

        return new(id, dataset.data)
    end
    Spectogram(dataset::ResonanceHierarchy) = begin
        """
        `Spectogram` is a set of spectograms grouped by slice.

        # Arguments

        - dataset:                  The ResonanceHierarchy.

        # Returns

        - spectogram_constituents:  The DataFrame containing the spectograms.
        """

        spectogram_constituents = []

        for (index, _) in enumerate(dataset.data)
            spectogram = Spectogram(SpectogramId(index), dataset)

            push!(spectogram_constituents, spectogram)
        end 

        return spectogram_constituents
    end
end

struct Morphophonological <: ResonanceSet
    id::MorphophonologicId
    morphophonological::DataFrame

    Morphophonological(id::MorphophonologicId, dataset::ResonanceHierarchy) = begin
        """
        `Morphophonological` is a set of morphophonologicals grouped by slice.

        # Arguments

        - id:                  The id of the DRS.
        - dataset:             The ResonanceHierarchy.

        # Returns

        - morphophonological:  The DataFrame containing the morphophonologicals.
        """

        return new(id, dataset.data)
    end
    Morphophonological(dataset::ResonanceHierarchy) = begin
        """
        `Morphophonological` is a set of morphophonologicals grouped by slice.

        # Arguments

        - dataset:                          The ResonanceHierarchy.

        # Returns

        - morphophonological_constituents:  The DataFrame containing the morphophonologicals.
        """

        morphophonological_constituents = []

        for (index, _) in enumerate(dataset.data)
            morphophonological = Morphophonological(MorphophonologicId(index), dataset)

            push!(morphophonological_constituents, morphophonological)  
        end 

        return morphophonological_constituents
    end
end

struct VOT <: ResonanceSet
    id::VOTId
    vot::DataFrame

    VOT(id::VOTId, dataset::ResonanceHierarchy) = begin
        """
        `VOT` is a set of VOTs grouped by slice.

        # Arguments

        - id:       The id of the DRS.
        - dataset:  The ResonanceHierarchy.

        # Returns

        - vot:      The DataFrame containing the VOTs.
        """

        return new(id, dataset.data)
    end
    VOT(dataset::ResonanceHierarchy) = begin
        """
        `VOT` is a set of VOTs grouped by slice.

        # Arguments

        - dataset:           The ResonanceHierarchy.

        # Returns

        - vot_constituents:  The DataFrame containing the VOTs.
        """

        vot_constituents = []

        for (index, _) in enumerate(dataset.data)
            vot = VOT(VOTId(index), dataset)

            push!(vot_constituents, vot)
        end 

        return vot_constituents
    end
end
# >>>>>>>>>>>>> END SENTENCE <<<<<<<<<<<<

# >>>>>>>>>>>>>>   COLLECTION   <<<<<<<<<<<<
struct ResonanceCollection <: ResonanceSet
    ids::Vector{ResonanceId}
    data::DataFrame

    ResonanceCollection(ids::Vector{ResonanceId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct PhonemeCollection <: ResonanceSet
    ids::Vector{PhonemeId}
    phoneme_data::DataFrame

    PhonemeCollection(ids::Vector{PhonemeId}, dataset::PHONEMEHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct SyllableCollection <: ResonanceSet
    ids::Vector{SyllableId}
    Syllable_data::DataFrame

    SyllableCollection(ids::Vector{SyllableId}, dataset::SYLLABLEHiararchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct ConsonantCollection <: ResonanceSet
    ids::Vector{ConsenantId}
    consonant_data::DataFrame

    ConsonantCollection(ids::Vector{ConsenantId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct VowelCollection <: ResonanceSet
    ids::Vector{VowelId}
    Syllable_data::DataFrame

    VowelCollection(ids::Vector{VowelId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct WordCollection <: ResonanceSet
    ids::Vector{WordId}
    word_data::DataFrame

    WordCollection(ids::Vector{WordId}, dataset::WORDHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct SentenceCollection <: ResonanceSet
    ids::Vector{SENTId}
    sentence_data::DataFrame

    SentenceCollection(ids::Vector{SENTId}, dataset::SENTHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct IntonationCollection <: ResonanceSet
    ids::Vector{IntonationId}
    intonation_data::DataFrame

    IntonationCollection(ids::Vector{IntonationId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct ConnectCollection <: ResonanceSet
    ids::Vector{ConnectId}
    connect_data::DataFrame

    ConnectCollection(ids::Vector{ConnectId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct FormantCollection <: ResonanceSet
    ids::Vector{FormantId}
    formant_data::DataFrame

    FormantCollection(ids::Vector{FormantId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct HNRCollection <: ResonanceSet
    ids::Vector{HNRId}
    hnr_data::DataFrame

    HNRCollection(ids::Vector{HNRId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct IntsenityCollection <: ResonanceSet
    ids::Vector{IntensityId}
    intsenity_data::DataFrame

    IntsenityCollection(ids::Vector{IntensityId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct PitchCollection <: ResonanceSet
    ids::Vector{PitchId}
    pitch_data::DataFrame

    PitchCollection(ids::Vector{PitchId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct ShimmerCollection <: ResonanceSet
    ids::Vector{ShimmerId}
    shimmer_data::DataFrame

    ShimmerCollection(ids::Vector{ShimmerId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct SpectogramCollection <: ResonanceSet
    ids::Vector{SpectogramId}
    spectogram_data::DataFrame

    SpectogramCollection(ids::Vector{SpectogramId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct MorphophonologicCollection <: ResonanceSet
    ids::Vector{MorphophonologicId}
    morphophonologic_data::DataFrame

    MorphophonologicCollection(ids::Vector{MorphophonologicId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end

struct VOTCollection <: ResonanceSet
    ids::Vector{VOTId}
    vot_data::DataFrame

    VOTCollection(ids::Vector{VOTId}, dataset::ResonanceHierarchy) = begin
        values = [id.value for id in ids]
        df = filter(:id => o -> o in values, dataset.data)

        return isempty(df) ? none : new(ids, df)
    end
end
# >>>>>>>>>>>> END COLLECTIONS <<<<<<<<<<<<
# >>>>>>>>>> END CONSTITUENTS <<<<<<<<<<
