# Definition Ids
#  Are simple integers, used to find data in a dataframe.

# >>>>>>>>>>   DRS hierarchy   <<<<<<<<<<
struct ResonanceId <: Id
    value::Int
end

struct PairId <: Id
    value::Int
end

struct SliceId <: Id
    value::Int
end

struct DRSId <: Id
    value::Int
end
# >>>>>>>>>> END DRS hierarchy <<<<<<<<<<

# >>>>>>>>>>   HARM hierarchy   <<<<<<<<<<
struct HarmonicId <: Id
    value::Int
end

struct HARMId <: Id
    value::Int
end
# >>>>>>>>>> END HARM hierarchy <<<<<<<<<<

# >>>>>>>>>>   SENT hierarchy   <<<<<<<<<<
struct PhonemeId <: Id
    value::Int
end

struct SyllableId <: Id
    value::Int
end

struct VowelId <: Id
    value::Int
end
struct ConsenantId <: Id
    value::Int
end

struct WordId <: Id
    value::Int
end

struct SENTId <: Id
    value::Int
end
# >>>>>>>>>> END SENT hierarchy <<<<<<<<<<

struct SpectogramId <: Id
    value::Int
end

struct PitchId <: Id
    value::Int
end

struct FormantId <: Id
    value::Int
end

struct IntensityId <: Id
    value::Int
end

struct HNRId <: Id
    value::Int
end

struct JitterId <: Id
    value::Int
end

struct ShimmerId <: Id
    value::Int
end

struct VOTId <: Id
    value::Int
end

struct DiphthongId <: Id
    value::Int
end

struct SliceSequenceId <: Id
    value::Int
end

struct FundamentalId <: Id
    value::Int
end

struct CopaId <: Id
    value::Int
end

struct NucleusId <: Id
    value::Int
end

struct IntonationId <: Id
    value::Int
end

struct RythmId <: Id
    value::Int
end

struct SegmentationId <: Id
    value::Int
end

struct MorphophonologicId <: Id
    value::Int
end

struct ConnectId <: Id
    value::Int
end

struct PhonotacticsId <: Id
    value::Int
end

struct PhraseId <: Id
    value::Int
end

struct SociophoneticsId <: Id
    value::Int
end

struct StressId <: Id
    value::Int
end

struct TempoId <: Id
    value::Int
end

struct FUNDId <: Id
    value::Int
end

struct REALId <: Id
    value::Int
end

struct ProsodicId <: Id
    value::Int
end


# >>>   CALL   <<<
# >>>>>>>>>>   DRS hierarchy   <<<<<<<<<<
resonanceId(i::Int) = ResonanceId(i)
pairId(i::Int) = PairId(i)
sliceId(i::Int) = SliceId(i)

DRSid(i::Int) = DRSId(i)
# >>>>>>>>>> END DRS hierarchy <<<<<<<<<<

# >>>>>>>>>>   HARM hierarchy   <<<<<<<<<<
harmonicId(i::Int) = HarmonicId(i)

HARMid(i::Int) = HARMId(i)
# >>>>>>>>>> END HARM hierarchy <<<<<<<<<<

# >>>>>>>>>>   SENT hierarchy   <<<<<<<<<<
phonemeId(i::Int) = PhonemeId(i)

syllableId(i::Int) = SyllableId(i)

vowelId(i::Int) = VowelId(i)
consenantId(i::Int) = ConsenantId(i)

wordId(i::Int) = WordId(i)

SENTid(i::Int) = SENTId(i)
# >>>>>>>>>> END SENT hierarchy <<<<<<<<<<
fundamentalId(i::Int) = FundamentalId(i)

FUNDid(i::Int) = FUNDId(i)
REALid(i::Int) = REALId(i)

sliceSeqId(i::Int) = SliceSequenceId(i)                                                  # Other dimension: DRS points directly to sliceId, not really implemented

copaId(i::Int) = CopaId(i)
nucleusId(i::Int) = NucleusId(i)

intonationId(i::Int) = IntonationId(i)
rythmId(i::Int) = RythmId(i)
stressId(i::Int) = StressId(i)
tempoId(i::Int) = TempoId(i)

morphophonologicsId(i::Int) = MorphophonologicsId(i)
connectId(i::Int) = ConnectId(i)
phonotacticsId(i::Int) = PhonotacticsId(i)
phraseId(i::Int) = PhraseId(i)
sociophoneticsId(i::Int) = SociophoneticsId(i)

spectogramId(i::Int) = SpectogramId(i)
pitchId(i::Int) = PitchId(i)
formantsId(i::Int) = FormantsId(i)
intensityId(i::Int) = IntensityId(i)
hnrId(i::Int) = HNRId(i)
jitterId(i::Int) = JitterId(i)
shimmerId(i::Int) = ShimmerId(i)
votId(i::Int) = VOTId(i)
diphthongId(i::Int) = DiphthongId(i)
