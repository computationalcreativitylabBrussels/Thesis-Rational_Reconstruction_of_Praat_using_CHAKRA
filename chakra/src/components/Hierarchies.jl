#=
Definition Hierarchies
Define here how to the CSV files are red and poured in Dataframes.
=#

# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
using DataFrames
using Statistics: mean
using LinearAlgebra

include("../../Persistence.jl")
using .Persistence
# >>>>>>>>>> END IMPORTS <<<<<<<<<<

# >>>>>>>>>>   CONSTANTS   <<<<<<<<<<
minimal_human_frequency = 20
maximal_human_frequency = 20000
time_error = 2 * 1e-1

overwrite_dict = Dict(                                                                   # Dictionary telling if the type needs to be overwritten or not. TODO change this
                      "Resonance" => false,
                      "PAIR" => false,
                      "SLICE" => false,
                      "DRS" => false,
                      "REAL" => false,
                      "FND" => false,
                      "HARM" => false,
                      "FORM" => false,
                      "PHO" => false,
                      "SYL" => false,
                      "WRD" => false,
                      "SENT" => false,
                     )
# >>>>>>>>>> END CONSTANTS <<<<<<<<<<

# >>>>>>>>>>   FUNCTIONS   <<<<<<<<<<
function check_if_constituent_exists(filepath::String, filetype::String, table_to::String = "")
    """
    `check_if_constituent_exists` checks if the constituent file exists.
    If it does not & it needs tob be overwritten. It will return it so.

    # Arguments

    - filepath:               The filepath to the CSV-file.
    - filetype:               The type of the constituent.
    - table_to:               The type of the JOIN-TABLE constituent.

    # Returns

    - read_constituent_file:  Whether to read the constituent file.
    - constituent_file_path:  The path to the constituent file.
    """

    out_file = get_output_path(filepath)
    
    constituent_file_path = "$(out_file)_-_CHATTER_-_$(filetype).csv"
    constituent_to_file_path = make_to_filepath(constituent_file_path, table_to)

    constituent_file_exists = check_file_exists(constituent_file_path)
    constituent_to_file_exists = table_to != "" ? check_file_exists(constituent_to_file_path) : true
    necessary_files_exist = constituent_file_exists && constituent_to_file_exists
    read_constituent_file = constituent_file_exists && get(overwrite_dict, filetype, false) == false

    return read_constituent_file, constituent_file_path
end

function get_x_cents_from_frequency(frequency::Float64, window_size::Float64)
    """
    `get_x_cents_from_frequency` will return x cents from the given frequency in Hz.

    # Arguments

    - frequency:         The frequency in Hz.
    - window_size:       The window size in seconds.

    # Returns

    - target_frequency:  The frequency in cents.
    """

    cent_fraction = window_size / 1200
    multiple = 2^(cent_fraction)

    target_frequency = frequency * multiple

    return target_frequency
end
function get_x_cents_around_frequency(frequency::Float64, window_size::Float64)
    """
    `get_x_cents_around_frequency` will return x cents around the given frequency in Hz.

    # Arguments

    - frequency:       The frequency in Hz.
    - window_size:     The window size in seconds.

    # Returns

    - frequency_dict:  The frequency in cents.
    """

    frequency_dict =  Dict("Below" => frequency, "Above" => frequency)

    frequency_dict["Below"] = get_x_cents_from_frequency(frequency, -window_size)
    frequency_dict["Above"] = get_x_cents_from_frequency(frequency, window_size)

    return frequency_dict
end

function make_to_filepath(file_path::String, to_filetype::String)
    """
    `make_to_filepath` will make the filepath to JOIN-TABLE constituent file.

    # Arguments

    - file_path:                The filepath to the CSV-file.
    - to_filetype:              The type of the constituent.

    # Returns

    - constituent_to_filetype:  The path to the JOIN-TABLE constituent file.
    """

    constituent_to_filetype = split(file_path, ".")[1]
    constituent_to_filetype = "$(constituent_to_filetype)_to_$(to_filetype).csv"

    return constituent_to_filetype
end

function turn_string_into_compex(s::String)
    """
    `turn_string_into_compex` will turn a string into a complex number.

    # Arguments

    - s:        The string to turn into a complex number.

    # Returns

    - complex:  The complex number.
    """


    s = replace(s, "(" => "", ")" => "", "j" => "im")

    complex = parse(Complex{Float64}, s)

    return complex
end

function add_resonances(resonances_index_dict::Dict{Int64, Vector{DataFrame}}, slide_size::Float64, verbose::Bool = false)
    """
    `add_resonances` will add two resonances.

    # Arguments

    - resonances_index_dict:  A dictinary of resonances.
                                                                    Key:    Index of the bin of the resonance - Gives the weighting factor.
                                                                    Value:  List of resonances in this bin.
    - slide_size:             The slide size.
    - verbose:                `verbose = false`\tWhether to print the progress or not.

    # Returns

    - power:                  The power of the combined resonance.
    """

    time_steps = collect(0:1e-3:slide_size)
    signal_sum  = []
    alpha = 0.90                                                                         # Weighing factor

    for t in time_steps                                                                  # Run over the time steps.
        s = 0.0

        for (index, resonances) in resonances_index_dict                                 # Per index get a list of resonances residing at this index.
            for r in resonances                                                          # Run over the list of resonances.
                r = DataFrame(r)
                resonance_in_time =  make_resonance_in_time(t, r)                        # Get the value of the resonance in the time domain.
                
                s += (alpha^index) * resonance_in_time                                   # Add the resonance to the sum.
            end 
        end

        push!(signal_sum, s)
    end
    
    n = length(signal_sum)
    rms = sqrt(sum(signal_sum .^ 2) / n) 
    power = rms^2

    power = real(power)

    return power
end

function get_pairs_in_range(pairs::DataFrame, minimal_frequency::Float64, maximal_frequency::Float64)
    """
    `get_pairs_in_range` will get the pairs in a certain range.

    # Arguments

    - pairs:              DataFrame containing all the pairs.
    - minimal_frequency:  The minimal frequency the pairs need to adhere to.
    - maximal_frequency:  The maximal frequency the pairs need to adhere to.

    # Returns

    - filtered_pairs:     DataFrame containing all the pairs in a certain range.
    """

    noice_limit = 1 * 1e3                                                                # Set a hard limit from which the resonances are no longer actual speech, but voiceless.
    filtered_pairs = DataFrame()

    for pair in eachrow(pairs)                                                           # Run over pairs to see which ones are in range.
        frequency = pair.frequency                                                       # Get information about the pair.
        frequency_high_enough = frequency >= minimal_frequency
        frequency_not_too_high = frequency <= maximal_frequency

        frequency_in_correct_band = frequency_high_enough && frequency_not_too_high

        frequency_in_correct_band && push!(filtered_pairs, pair)                         # Add the pair to the filtered pairs if it is in range.
    end
    
    return filtered_pairs
end

function get_harmonics(pairs::DataFrame, pair_id::Int64, power_treshold::Float64, window_size::Float64, N::Int64, max_freq::Float64, frequency::Float64)
    """
    `get_harmonics` will get the harmonics of a pair.

    # Arguments

    - pairs:                 DataFrame containing all the pairs.
    - pair_id:               The id of the pair.
    - power_treshold:        The power treshold.
    - window_size:           The window size.
    - N:                     The number of harmonics to look at.
    - max_freq:              The maximum frequency to look at.
    - frequency:             The frequency of the pair.

    # Returns

    - harmonics_dict:        A dictionary of harmonics.
    - frequencies_to_check:  The frequencies to check.
    """

    harmonics_dict = Dict()
    frequencies_to_check = [frequency * index for index in range(1, N)]                  # Get frequencies of the harmonics.
    filter!(x -> x <= max_freq, frequencies_to_check)

    for pair in eachrow(pairs)                                                           # Run over the pairs in the slice to filter on window & power.
        pid = pair.id
        not_current_pair = pid != pair_id

        !not_current_pair && continue                                                    # Skip the current pair as it is already included.

        power = pair.power
        power_high_enoug = power >= power_treshold

        !power_high_enoug && continue                                                    # Skip the pair if it doesn't have enough power.

        pair_freq = pair.frequency

        for (index, freq) in enumerate(frequencies_to_check)                             # Run over the multiples of the frequency.
            box = get_x_cents_around_frequency(freq, window_size)                        # Get the window in which to look.
            lower_bound = box["Below"]
            higher_bound = box["Above"]

            freq_not_too_low = pair_freq >= lower_bound
            freq_not_too_high = pair_freq <= higher_bound
            freq_in_window = freq_not_too_low && freq_not_too_high

            !freq_in_window && continue                                                  # Skip this frequency if it is not in the window.

            pairs_on_harmonic = get!(harmonics_dict, index, DataFrame())                 # Get the harmonics at this frequency.
            push!(pairs_on_harmonic, pair)                                               # Add the pair to the harmonics.
            harmonics_dict[index] = pairs_on_harmonic                                    # Add the harmonics to the dict.
        end
    end

    return harmonics_dict, frequencies_to_check
end
# >>>>>>>>>> END FUNCTIONS <<<<<<<<<<

# >>>>>>>>>>   DRS hierarchy   <<<<<<<<<<
struct ResonanceHierarchy <: Hierarchy    
    """
    `ResonanceHierarchy` contains the dataframe to be used in a Resonance-Constituent.
    Forming the basic blocks of the Chakra-datastructure.

    ---
    
    - `data::DataFrame`:  The DataFrame to be used as Resonance-Constituent.
    """

    data::DataFrame

    ResonanceHierarchy(filepath::String) = begin
        """
        `ResonanceHierarchy` is the constructor of the DRSHiarcy.
        It will read a CSV-file and compile it into a DataFrame to be used as Resonance-Constituent.

        # Arguments

        - filepath:  The filepath to the CSV-file.

        # Returns

        - A new ResonanceHierarchy.
        """

        filename = basename(filepath)
        name, _ = splitext(filename)
        
        read_drs_file, drs_file_path = check_if_constituent_exists(                      # Check if the constituent already exists. If so and we don't need to over write it, just read it.
                                                                   filepath,
                                                                   "Resonance",
                                                                   ""
                                                                  )

        if read_drs_file                                                                 # Read the file if allowed.
            df = DataFrame(CSV.File(drs_file_path))
        else    
            df = DataFrame(CSV.File(filepath))

            df_has_onset_column = hasproperty(df, :onset)
            df_has_onsets_column = hasproperty(df, :onsets)

            onset_needs_tobe_renamed = !df_has_onset_column && df_has_onsets_column
            rewrite_drs_file = false

            if onset_needs_tobe_renamed                                                  # Correct onsets to onset for uniformity.
                rename!(df, :onsets => :onset)
            end
            if !hasproperty(df, :t)                                                      # Sometimes the file does not yet have a time column if that is the case add it to the CSV-file.
                time_column = df.onset ./ df.sample_rate

                df[!, :t] = time_column

                rewrite_drs_file = true
            end
            if !hasproperty(df, :duration_t)
                duration_column = df.duration ./ df.sample_rate

                df[!, :duration_t] = duration_column

                rewrite_drs_file = true
            end

            rewrite_drs_file ? CSV.write(drs_file_path, df) : nothing

            rename!(df, :onset => :onset_raw, :t => :onset)                              # Rename columns to fit betterin Constituent.

            df[!,:id] = collect(1:size(df)[1])                                           # add unique ID for every resonance.           
            df[!, :path] = fill(filepath, nrow(df))
            df[!, :filename] = fill(name, nrow(df))
            
            CSV.write(drs_file_path, df)                                                 # Write to CSV-file for easier access.
        end

        new(df)
    end
end

struct PAIRHierarchy <: Hierarchy
    """
    `PAIRHierarchy` contains the dataframe to be used in a Pair-Constituent.
    Pairs combine the positive & negative phase of a Resonance & contain joint information.

    ---

    - `data::DataFrame`:                The DataFrame to be used as Pair-Constituent.
    - `data_to_resonances::DataFrame`:  The DataFrame used to link the pairs & resonances - consisting of IDs.
    - `drsHierarchy::DRSHierarchy`:     The DRSHierarchy the pairs are based on.
    """

    data::DataFrame
    data_to_resonances::DataFrame                                                        # Used as JOIN-TABLE to connect the pairs & resonances.
    drsHierarchy::ResonanceHierarchy                                                           # In order to have access to the DRSHierarchy.

    # >>>>>>>>>>   CONSTRUCTOR   <<<<<<<<<<
    function _compile_PAIRHierarchy(resonanceHierarchy::ResonanceHierarchy, filepath::String)
        """
        `_compile_PAIRHierarchy` is a helper function for the PAIRHiarcy.
        This function will receive a ResonanceHierarchy and compile it into a DataFrame to be used as Constituent.
        It will run over all resonaces & per resonance make a filtered list of the rest of the resonances based on onset, duration & frequency.
        We keep a list of seen resonances to avoid duplicates.

        # Arguments

        - resonanceHierarchy:  The ResonanceHierarchy.
        - filepath:            The filepath to the CSV-file.

        # Returns

        - data:                The Pair DataFrame.
        - data_to_resonances:  The JOIN-TABLE to pair the pairs & resonances.
        """

        drs_data = resonanceHierarchy.data                                               # Getting the data from the DRSHierarchy.

        data = DataFrame()                                                               # Creating the bins to put the output in. 
        data_to_resonances = DataFrame()

        read_pair_file, pair_file_path = check_if_constituent_exists(                    # Check if the constituent already exists. If so and we don't need to over write it, just read it.
                                                                     filepath,
                                                                     "PAIR",
                                                                     "Resonance"
                                                                    )
        pair_to_drs_path = make_to_filepath(pair_file_path, "Resonance")
       
        if read_pair_file                                                                # Read the file if allowed.
            data = DataFrame(CSV.File(pair_file_path))
            data_to_resonances = DataFrame(CSV.File(pair_to_drs_path))
        else                                                                             # Ohterwise compile the pairs.
            data = DataFrame()                                                           # Variables to put data in.
            data_to_resonances = DataFrame()
            resonances_seen = []
            onset_dict = Dict()                                                          # A dictionary that has as key the onset and as value a dictionary with all the frequencies as keys and pair_ids as value.

            index::Int64 = 0

            for resonance in eachrow(drs_data)                                           # Run over the existing resonances to process them.
                resonance_id = resonance.id
                resonance_not_yet_seen = !(resonance_id in resonances_seen)              # Boolean to avoid duplicates.

                !resonance_not_yet_seen && continue                                      # Skip if already seen.

                onset = resonance.onset                                                  # Get information from the resonance.
                duration = resonance.duration_t
                frequency = abs(resonance.frequency)
                sample_rate = resonance.sample_rate
                amplitude = resonance.amplitude
                decay = resonance.decay
                power = resonance.power

                frequencies_on_onset = get(onset_dict, onset, Dict())                    # Get all the resonances with the same onset.
                pair_id_on_frequency = get(frequencies_on_onset, frequency, -1)          # Get the pair_id with the same frequency.

                if pair_id_on_frequency == -1                                                # If there is not yet a pair for the frequency make one.
                    push!(onset_dict, onset => Dict(frequency => index))                 # Add the pair_id to the dictionary.

                    join_df = DataFrame(pair_id = index, resonance_id = resonance_id)    # Add the pair_id to the JOIN-TABLE.
                    df = DataFrame(                                                      # Actually make the dataframe for this pair.          
                                   id = Int(round(index)),
                                   onset = onset,
                                   duration = duration,
                                   frequency = frequency,
                                   sample_rate = sample_rate,
                                   amplitude = amplitude,
                                   decay = decay,
                                   power = power
                                  )
                
                    index += 1

                    append!(data, df)
                else
                    join_df = DataFrame(
                                        pair_id = pair_id_on_frequency,
                                        resonance_id = resonance_id
                                       )
                end                

                append!(data_to_resonances, join_df)
            end

            CSV.write(pair_file_path, data)                                              # Write dataframes to CSV-file.
            CSV.write(pair_to_drs_path, data_to_resonances)
        end
        
        return data, data_to_resonances
    end

    PAIRHierarchy(filepath::String) = begin
        """
        `PAIRHierarchy` is the constructor of the PAIRHiarcy.
        It will read CSV-file and compile it into a DataFrame to be used as Pair-Constituent.

        # Arguments

        - filepath:  The filepath to the CSV-file.

        # Returns

        - A new PAIRHierarchy.        
        """

        resonanceHierarchy = ResonanceHierarchy(filepath)
        
        data, data_to_resonances = _compile_PAIRHierarchy(resonanceHierarchy, filepath)

        return new(data, data_to_resonances, resonanceHierarchy)
    end
    PAIRHierarchy(resonanceHierarchy::ResonanceHierarchy, filepath::String) = begin
        """
        `PAIRHierarchy` is the constructor of the PAIRHiarcy.
        It will receive a DRSHierarchy and compile it into a DataFrame to be used as Pair-Constituent.

        # Arguments

        - drs:       The DRSHierarchy.
        - filepath:  The filepath to the CSV-file.

        # Returns

        - A new PAIRHierarchy.        
        """

        data, data_to_resonances = _compile_PAIRHierarchy(resonanceHierarchy, filepath)

        return new(data, data_to_resonances, resonanceHierarchy)
    end
    # >>>>>>>>>> END CONSTRUCTOR <<<<<<<<<<
end

struct SLICEHierarchy <: Hierarchy
    """
    `SLICEHierarchy` contains the slices.
    
    ---
    
    - `data::DataFrame`:               The DataFrame to be used as Slice-Constituent.
    - `slice_power::DataFrame`:        The DataFrame to assign a power sum to each slice.
    - `pairHierarchy::PAIRHierarchy`:  In order to have access to the PAIRHierarchy.
    """

    data::DataFrames.DataFrame
    slice_power::DataFrames.DataFrame
    pairHierarchy::PAIRHierarchy                                                         # In order to have access to the PAIRHierarchy.

    # >>>>>>>>>>   CONSTRUCTOR   <<<<<<<<<<
    function _compile_SLICEHierarchy(pairHierarchy::PAIRHierarchy, filepath::String)
        """
        `_compile_SLICEHierarchy` is a helper function for the SLICEHierarchy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Slice-Constituent.

        # Arguments

        - pairHierarchy:   The PAIRHiarcy.
        - filepath:        The filepath to the CSV-file.

        # Returns

        - df:              The DataFrame to be used as Slice-Constituent.
        - pair_power_sum:  The DataFrame to assign a power sum to each slice.
        """

        df = DataFrame()                                                                 # Creating the bin to put the output in.
        pair_power_sum = DataFrame()

        drsHierarchy = pairHierarchy.drsHierarchy
        pairs = pairHierarchy.data

        read_slice_file, pair_slice_path = check_if_constituent_exists(                  # Check if the file already exists and it does not need to be overwritten.
                                                                       filepath,
                                                                       "SLICE",
                                                                       "power"
                                                                      )
        power_file_path = make_to_filepath(pair_slice_path, "power")
        
        if read_slice_file                                                               # If the file already exists, read it.
            df = DataFrame(CSV.File(pair_slice_path))
            pair_power_sum = DataFrame(CSV.File(power_file_path))
        else                                                                             # Otherwise create it.

            resonances_per_pair_dict = Dict()
            slice_size = 0.0
            
            for (index, pair) in enumerate(eachrow(pairs))                               # Run through all pairs & calculate the slice id.
                pair_id = pair[:id]
                onset = pair[:onset]
                index == 1 ? slice_size = pair[:duration] : nothing
                
                slice_id = Int(round(div(onset, slice_size)))
                
                resonances = get_resonances_in_pair(                                     # Get all the resonances in a pair.
                                                    pair_id,
                                                    drsHierarchy,
                                                    pairHierarchy
                                                   )

                for resonance in eachrow(resonances)                                     # Run over all the resonances in the pair.
                    resonance = DataFrame(resonance)

                    push!(get!(resonances_per_pair_dict, pair_id, []), resonance)
                end

                d = DataFrame(id = slice_id, pair_id = pair_id)

                append!(df, d)
            end

            min_slice_id = minimum(df[:, :id])                                           # Get the minimum slice id.
            max_slice_id = maximum(df[:, :id])                                           # Get the maximum slice id.

            for i in min_slice_id:max_slice_id                                           # Run over all slices.
                resonances_in_slice = DataFrame[]
                pairs_in_slice = df[df[:, :id] .== i, :]                                 # Get the pairs in the slice.

                for pair in eachrow(pairs_in_slice)                                      # Run over each pair in the slice in order to get the resonances in the slice.
                    pair_id = Int(round(pair.id))
                    
                    pair_resonances = get!(resonances_per_pair_dict, pair_id, [])        # Get the resonances in the pair.
                    append!(resonances_in_slice, pair_resonances)
                end

                resonances_dict = Dict(0 => resonances_in_slice)

                slice_sum_power = add_resonances(resonances_dict, slice_size, false)                 # Adding the resonances together in order to get the power of the sum of resonaces.
                start_time = i * slice_size
                end_time = start_time + slice_size

                d = DataFrame(
                              slice_id = i,
                              slice_power = slice_sum_power,
                              start_time = start_time,
                              end_time = end_time
                             )

                append!(pair_power_sum, d)
            end

            CSV.write(pair_slice_path, df)
            CSV.write(power_file_path, pair_power_sum)
        end

        return df, pair_power_sum
    end

    SLICEHierarchy(pairHierarchy::PAIRHierarchy, filepath::String) = begin
        """
        `SLICEHierarchy` is the constructor of the SLICEHiarcy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Slice-Constituent.

        # Arguments

        - pairHierarchy:  The PAIRHiarcy.
        - filepath:       The filepath to the CSV-file.

        # Returns

        - A new SLICEHierarchy.        
        """
        
        slice_to_pairs, pair_power_sum = _compile_SLICEHierarchy(pairHierarchy, filepath)

        return new(slice_to_pairs, pair_power_sum, pairHierarchy)
    end
    SLICEHierarchy(filepath::String) = begin
        """
        `SLICEHierarchy` is the constructor of the SLICEHiarcy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Slice-Constituent.

        # Arguments

        - filepath:  The filepath to the CSV-file.

        # Returns

        - A new SLICEHierarchy.        
        """

        pairHierarchy = PAIRHierarchy(filepath)

        slice_to_pairs, pair_power_sum = _compile_SLICEHierarchy(pairHierarchy, filepath)

        return new(slice_to_pairs, pair_power_sum, pairHierarchy)
    end
    # >>>>>>>>>> END CONSTRUCTOR <<<<<<<<<<
end

struct DRSHierarchy <: Hierarchy
    """
    `DRSHierarchy` is a DataFrame to be used as Constituent.
    
    # Arguments:
    
    - `data::DataFrame`:                 The DataFrame to be used as Constituent.
    - `sliceHierarchy::SLICEHierarchy`:  The SliceHierarcy.
    """

    data::DataFrame
    sliceHierarchy::SLICEHierarchy

    function _compile_DRSHierarchy(sliceHierarchy::SLICEHierarchy, filepath::String, index::Integer = 0)
        """
        `_compile_DRSHierarchy` is a helper function for the DRSHiararchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments:

        - sliceHierarchy:  The SLICEHiarcy.
        - filepath:        The filepath to the CSV-file.
        - index:           `index = 0`\tThe index of the sentence.

        # Returns:

        - data:            The DataFrame to be used as Constituent.
        """

        slices = sliceHierarchy.data                                                     # Get information from the SLICEHierarcy.

        data = DataFrame()

        read_DRS_file, DRS_file_path = check_if_constituent_exists(                      # Check if the constituent already exists. If so and we don't need to over write it, just read it.
                                                                   filepath,
                                                                   "DRS",
                                                                   ""
                                                                  )

        if read_DRS_file                                                                 # Read the file if allowed. 
            data = CSV.read(DRS_file_path, DataFrame)
        else                                                                             # Else compute the DRS.              
            slice_ids_seen = Set{Int64}()                                                # Keep track of the slice ids already seen.

            for slice in eachrow(slices)
                slice_id = slice[:id]                                                    # Get the slice id.

                slice_already_seen = slice_id in slice_ids_seen                          # Check if the slice id is already seen.

                slice_already_seen && continue                                           # If the slice id is already seen continue to next slice.

                d = DataFrame(slice_id = slice_id, id = index)

                append!(data, d)
                push!(slice_ids_seen, slice_id)
            end

            CSV.write(DRS_file_path, data)                                               # Write to CSV-file for easier access.
        end

        return data
    end

    
    DRSHierarchy(filepath::String, index::Integer = 0) = begin
        """
        `DRSHierarchy` is the constructor of the DRSHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments:

        - filepath:      The filepath to the CSV-file.
        - index:         `index = 0`\tThe index of the sentence.

        # Returns:

        - DRSHierarchy:  The SENTHiararchy.
        """

        sliceHierarchy = SLICEHierarchy(filepath)
        data = _compile_DRSHierarchy(sliceHierarchy, filepath, index)

        return new(data, sliceHierarchy)
    end
    DRSHierarchy(sliceHierarchy::SLICEHierarchy, filepath::String, index::Integer = 0) = begin
        """
        `DRSHierarchy` is the constructor of the DRSHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments:

        - sliceHierarchy:  The SLICEHiarcy.
        - filepath:        The filepath to the CSV-file.
        - index:           `index = 0`\tThe index of the sentence.

        # Returns:

        - DRSHierarchy:    The DRSHiararchy.
        """

        data = _compile_DRSHierarchy(sliceHierarchy, filepath, index)

        return new(data, sliceHierarchy)
    end
end
# >>>>>>>>>> END DRS hierarchy <<<<<<<<<<

# >>>>>>>>>>   REAL hierarchy   <<<<<<<<<<
struct REALHierarchy <: Hierarchy
    """
    `REALHierarchy` contains only the real part of the resonances.
    The real part of the resonances are those resonances that have a positive frequency.

    ---

    - `data::DataFrame`:    The DataFrame containing the real part of the resonances.
    - `drs::DRSHierarchy`:  The DRSHierarchy that the REALHierarchy is based on.
    """

    data::DataFrame
    drs::ResonanceHierarchy

    function _compile_REALHierarchy(resonanceHierarchy::ResonanceHierarchy, filepath::String, index::Integer = 0)
        """
        `compile_REALHierarchy` will compile a DRSHierarchy into a REALHierarchy.
        It will take a DRSHierarchy and compile it into a DataFrame to be used as REAL-Constituent.

        # Arguments

        - resonanceHierarchy:  The ResonanceHierarchy.
        - filepath:            The filepath to the CSV-file.
        - index:               `index = 0`\tThe index of the sentence.

        # Returns

        - data:                The DataFrame to be used as REAL-Constituent.
        """

        resonaces = resonanceHierarchy.data
        data = DataFrame()

        read_real_file, real_file_path = check_if_constituent_exists(                    # Check if the constituent already exists. If so and we don't need to over write it, just read it.
                                                                     filepath,
                                                                     "REAL",
                                                                     ""
                                                                    )

        if read_real_file                                                                # Read the file if allowed.
            df = DataFrame(CSV.File(real_file_path))

            append!(data, df)
        else                                                                             # Else compute the REAL.

            index = 0

            for resonance in eachrow(resonaces)                                          # Run over all the resonances.
                frequency = resonance.frequency
                positive_frequency = frequency > 0

                positive_frequency && continue                                           # Skip if the frequency is not positive.

                resonance_id = resonance.id
                d = DataFrame(id = index, resonance_id = resonance_id)

                append!(data, d)
                index += 1
            end


            CSV.write(real_file_path, data)                               # Write to CSV-file for easier access.
        end

        return data
    end

    REALHierarchy(filepath::String, index::Integer = 0) = begin
        """
        `REALHierarchy` is the constructor of the REALHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Resonance-Constituent.

        # Arguments

        - filepath:  The filepath to the CSV-file.
        - index:     `index = 0`\tThe index of the sentence.

        # Returns

        - A new REALHierarchy.
        """

        drsHierarchy = ResonanceHierarchy(filepath)

        df = _compile_REALHierarchy(drsHierarchy, filepath, index)

        new(df, drsHierarchy)
    end
    REALHierarchy(drsHierarchy::ResonanceHierarchy, filepath::String, index::Integer = 0) = begin
        """
        `REALHierarchy` is the constructor of the REALHierarchy.
        It will take a DRSHierarchy and compile it into a DataFrame to be used as Resonance-Constituent.

        # Arguments

        - drsHierarchy:  The DRSHierarchy.
        - filepath:      The filepath to the CSV-file.
        - index:         `index = 0`\tThe index of the sentence.

        # Returns

        - A new REALHierarchy.
        """

        df = _compile_REALHierarchy(drsHierarchy, filepath, index)

        new(df, drsHierarchy)
    end
end
# >>>>>>>>>> END REAL hierarchy <<<<<<<<<<

# >>>>>>>>>>   FORMAND hierarchy   <<<<<<<<<<
struct FUNDHierarchy <: Hierarchy
    """
    `FUNDHierarchy` contains only the fundamental harmonics of the resonances.

    ---

    - `data::DataFrame`:               The DataFrame containing the fundamental harmonics of the resonances.
    - `pairHierarchy::PAIRHierarchy`:  The PAIRHierarchy that the FUNDHierarchy is based on.
    """

    data::DataFrame
    SLICEHierarchy::SLICEHierarchy

    function _transform_pair_to_fundamental(pair::DataFrameRow, id::Int64, slice_id::Int64, power_sum::Float64)
        """
        `_transform_pair_to_fundamental` will transform a pair into a fundamental.

        # Arguments:

        - pair:         The DataFrame containing the pair.
        - id:           The id of the fundamental.
        - slice_id:     The id of the slice.
        - power_sum:    The power sum of the harmonics.

        # Returns:

        - fundamental:  The DataFrame containing the fundamental.
        """

        pair_id = pair.id
        frequency = pair.frequency
        onset = pair.onset

        fundamental = DataFrame(
                                id = id,
                                pair_id = pair_id,
                                slice_id = slice_id,
                                power_sum = power_sum,
                                frequency = frequency,
                                onset = onset
                               )

        return fundamental
    end 
    function _compute_power_sum(pair_id::Integer, pairs::DataFrame, sliceHierarchy::SLICEHierarchy,  window_size::Float64, power_treshold::Float64)
        """
        `_compute_power_sum` will compute the power sum of the harmonics of a given frequency.
        It will do this by running through the harmonics look at a "window" of resonances around the target frequency.
        Sum the resonances and take the power of this sum.

        # Arguments:

        - pair_id:         The id of the current pair.
        - pairs:           The DataFrame containing the pairs.
        - sliceHierarchy:  The SLICEHierarchy.
        - window_size:     The window size.
        - power_treshold:  The power treshold.

        # Returns:

        - power_sum:       The power sum.

        """

        pair_Hierarchy = sliceHierarchy.pairHierarchy
        drsHierarchy = pair_Hierarchy.drsHierarchy

        N = 10
        max_frequency = maximum(pairs.frequency)

        frequency = pairs[pairs.id .== pair_id, :frequency][1]        
        duration = pairs[pairs.id .== pair_id, :duration][1]
        
        resonances_in_current_pair = get_resonances_in_pair(
                                                            pair_id,
                                                            drsHierarchy,
                                                            pair_Hierarchy
                                                           )
        resonances_in_current_pair_list = DataFrame[]

        power_sum = 0.0

        for resonance in eachrow(resonances_in_current_pair)                             # Push the resonances of the current pair onto the list as first resonances.
            resonance = DataFrame(resonance)
            power_sum = resonance.power

            push!(resonances_in_current_pair_list, resonance)
        end

        resonances_dict = Dict(0 => resonances_in_current_pair_list)

        harmonic_dict, freqs_to_chck = get_harmonics(                                    # Get the harmonics of the current pairs.
                                                     pairs,
                                                     pair_id,
                                                     power_treshold,
                                                     window_size,
                                                     N,
                                                     max_frequency,
                                                     frequency
                                                    )

        for (harmonic, pairs_df) in harmonic_dict                                        # Run over the harmonics to get the resonances of said pairs.
            for p in eachrow(pairs_df)
                resonances = get_resonances_in_pair(
                                                    p.id,
                                                    drsHierarchy,
                                                    pair_Hierarchy
                                                   )
                resonances_at_harmonic = get!(resonances_dict, harmonic, [])
                
                for resonance in eachrow(resonances)
                    resonance = DataFrame(resonance)
                    push!(resonances_at_harmonic, resonance)
                end

                resonances_dict[harmonic] = resonances_at_harmonic
            end
        end

        power_sum = add_resonances(resonances_dict, duration, true)

        return power_sum
    end

    function _check_fundamentals_compress(pairs::DataFrame, sliceHierarchy::SLICEHierarchy,  fundamentals::DataFrame, window_size::Float64, power_treshold::Float64, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency, verbose::Bool = false)
        """
        `_check_fundamentals_compress` will check if the fundamentals are compressed.
        It will run over all the fundamentals & check if it is an actual fundamental or a harmonic.

        # Arguments

        - pairs:              The pairs to run over.
        - sliceHierarchy:     The SLICEHierarchy to run over.
        - fundamentals:       The fundamentals to check.
        - window_size:        The window size to look at.
        - power_treshold:     The power treshold that needs to be crossed in order to count the resonance.
        - min_frequency:      `min_frequency = minimal_human_frequency`\tThe minimum frequency to look at.
        - max_frequency:      `max_frequency = maximum_human_frequency`\tThe maximum frequency to look at.
        - verbose:            `verbose = false`\tWhether or not to print the progress.

        # Returns

        - fundamentals_real:  The DataFrame containing the real fundamental harmonics.
        """

        fundamentals_real = copy(fundamentals)

        sort!(fundamentals, :frequency)
        fundamental_is_harmonic = Dict{Int64, Bool}()

        for index in 1:size(fundamentals)[1]                                             # Run over everything.
            fundamental_candidate = fundamentals[index, :]                               # Get info of current fundamental.
            frequency = fundamental_candidate.frequency
            fundamental_pair_id = fundamental_candidate.pair_id
            power_sum = fundamental_candidate.power_sum

            get(fundamental_is_harmonic, fundamental_pair_id, false) && continue         # Check if is not already found as harmonic.

            for jndex in index + 1:size(fundamentals)[1]                                 # Run over consequent fundamentals.
                potential_harmonic = fundamentals[jndex, :]                              # Get info of potential harmonic.
                potential_harmonic_frequency = potential_harmonic.frequency
                potential_harmonic_pair_id = potential_harmonic.pair_id
                potential_harmonic_slice_id = potential_harmonic.slice_id

                box = get_x_cents_around_frequency(
                                                   potential_harmonic_frequency,
                                                   window_size
                                                  )
                freq_max = box["Above"]
                freq_min = box["Below"]

                get(fundamental_is_harmonic, potential_harmonic_pair_id, false) && continue        # Check if is not already found as harmonic.

                harmonic_factor = potential_harmonic_frequency / frequency               # Check if it is a harmonic.
                int_harmonic_factor = round(harmonic_factor)

                int_harmonic_factor <= 1 && continue

                frequency_difference = abs(potential_harmonic_frequency - (frequency * int_harmonic_factor))

                frequency_difference > window_size && continue
                
                fundamental_is_harmonic[potential_harmonic_pair_id] = true

                pairs_to_check = get_pairs_in_slice(                                     # Get the actual pairs to check.
                                                    potential_harmonic_slice_id,
                                                    sliceHierarchy,
                                                    )
                closet_pair = nothing
                smallest_freq_difference = Inf
            
                for pair in eachrow(pairs_to_check)
                    pair_freq = pair.frequency

                    pair_freq < min_frequency && continue
                    pair_freq > max_frequency && continue
                    
                    pair_power = pair.power

                    pair_power < power_treshold && continue
                    
                    pair_id = pair.id
                    get(fundamental_is_harmonic, pair_id, false) && continue

                    freq_diff = abs(pair.frequency - potential_harmonic_frequency)
                    
                    freq_diff > window_size && continue

                    smallest_freq_difference = freq_diff
                    closet_pair = pair
                end
                
                isnothing(closet_pair) && continue

                fundamental_is_harmonic[closet_pair.id] = true
                fundamental_is_harmonic[potential_harmonic_pair_id] = true

                fundamentals_real[index, :power_sum] = power_sum
                fundamentals_real[jndex, :] = _transform_pair_to_fundamental(
                                                                             closet_pair,
                                                                             index,
                                                                             potential_harmonic_slice_id,
                                                                             power_sum
                                                                            )[1, :]
            end
        end
                
        return fundamentals_real
    end
    function _check_fundamentals_smoothing_mean(pairs::DataFrame, sliceHierarchy::SLICEHierarchy, fundamentals::DataFrame, window_size::Float64, verbose::Bool = false)
        """
        `_check_fundamentals_smoothing_mean` will check if the fundamentals are compressed.
        It will run over all the fundamentals & check if it is an actual fundamental or a harmonic.

        # Arguments

        - pairs:              The pairs to run over.
        - sliceHierarchy:     The SLICEHierarchy to run over.
        - fundamentals:       The fundamentals to run over.
        - window_size:        The window size to look at.
        - verbose:            `verbose = false`\tWhether or not to print the progress.

        # Returns

        - fundamentals_real:  The DataFrame containing the real fundamental harmonics.
        """

        fundamentals_real = DataFrame()
        number_of_fundamentals = size(fundamentals)[1]
        N_neighbors = 3
        
        sort!(fundamentals, :onset)

        for i in 1:number_of_fundamentals                                                # Run over the unique frequencies to see for compression.
            fundamental  = fundamentals[i, :]

            start_index = max(1, i - N_neighbors)
            end_index = min(number_of_fundamentals, i + N_neighbors)

            index_smaller_N = i <= N_neighbors
            index_larger_N = i > number_of_fundamentals - N_neighbors
            is_boundary = index_smaller_N || index_larger_N

            if is_boundary
                push!(fundamentals_real, fundamentals[i, :])

                continue
            end

            neighbour_indeces = [index for index in start_index:end_index if index != i]

            neighbour_frequencies = fundamentals[neighbour_indeces, :frequency]
            mean_frequency = mean(neighbour_frequencies)

            box = get_x_cents_around_frequency(mean_frequency, window_size)              # Get frequency box.
            frequency_min = box["Below"]
            frequency_max = box["Above"]

            frequency_in_window = fundamental.frequency in frequency_min:frequency_max

            pair_id = fundamental.pair_id
            fundamental_id = fundamental.id
            fundamental_power_sum = fundamental.power_sum
            slice_id = fundamental.slice_id

            fundamental_as_pair = filter(:id => x -> x == pair_id, pairs)[1, :]

            pair_to_push = _transform_pair_to_fundamental(
                                                          fundamental_as_pair,
                                                          fundamental_id,
                                                          slice_id,
                                                          fundamental_power_sum
                                                         )
            if (!frequency_in_window)
                pairs_to_check = get_pairs_in_slice(slice_id, sliceHierarchy)
                number_of_pairs = size(pairs_to_check)[1]

                if (number_of_pairs > 0)
                    freq_diff = Inf
                    closest_pair = fundamental_as_pair

                    for pair in eachrow(pairs_to_check)
                        pair_freq = pair.frequency
                        loc_freq_diff = abs(pair_freq - mean_frequency)

                        diff_smaller = loc_freq_diff < freq_diff

                        !diff_smaller && continue

                        closest_pair = pair
                        freq_diff = loc_freq_diff
                    end

                    pair_to_push = _transform_pair_to_fundamental(
                                                                  closest_pair,
                                                                  fundamental_id,
                                                                  slice_id,
                                                                  fundamental_power_sum
                                                                 )
                end
            end

            append!(fundamentals_real, pair_to_push)
        end

        return fundamentals_real
    end

    function _compile_FUNDHierarchy_helper(latest_id::Int64, pairs::DataFrame, sliceHierarchy::SLICEHierarchy, window_size::Float64, power_treshold::Float64, verbose::Bool = false)
        """
        `_compile_FUNDHierarchy_helper` is a helper function for `_compile_FUNDHierarchy`.
        It will run over the pairs and find the fundamental harmonics.
        ---
        It will do this by first finding the frequencies that needs to be checked.
        After this is done it runs over these frequencies and takes all the pairs in the given window.
        All powers are summed and added to `power_sum`.
        ---

        # Arguments

        - latest_id:       The latest id used in previous slice.
        - pairs:           The pairs to run over.
        - sliceHierarchy:  The SLICEHierarchy to run over.
        - window_size:     The window size to look at.
        - power_treshold:  The power treshold that needs to be crossed in order to count the resonance.
        - verbose:         `verbose = false`\tWhether to print the progress or not.

        # Returns

        - df:              A DataFrame with the FUNDs.  
        - final_id:        The latest id used in this slice.
        """

        df = DataFrame()
        amount_of_pairs = size(pairs)[1]
        final_id = latest_id + amount_of_pairs
                
        sort!(pairs, :frequency)

        for (i, pair) in enumerate(eachrow(pairs))                                       # Run over the pairs to find the FUNDs.
            power = pair.power
            is_too_small = power < power_treshold

            is_too_small && continue                                                     # If the power is below the tresho
            
            frequency = pair.frequency                                                   # Get information about each pair.
            pair_id = pair.id

            verbose ? println("\t\tProcessing pair $i)\t$frequency Hz") : nothing
            
            power_sum = _compute_power_sum(                                              # Get the fundamentalness of this pair.
                                           pair_id,
                                           pairs,
                                           sliceHierarchy,
                                           window_size,
                                           power_treshold,
                                          )
            
            id = latest_id + i

            d = _transform_pair_to_fundamental(                                          # Turn a pair into a fundamental.
                                               pair,
                                               id,
                                               0,
                                               power_sum
                                              )            
            
            append!(df, d)
        end

        amount_of_df = size(df)[1]
        there_are_rows = amount_of_df > 0                                                # Check if there are rows in the DataFrame.

        !there_are_rows && return false, latest_id                                       # If there are no rows return false.

        max_freq = maximum(df.frequency)
        min_frequency = minimum(df.frequency)

        df = _check_fundamentals_compress(                                               # Check if the fundamentals need to be compressed in case there chosen for a harmonic.
                                          pairs,
                                          sliceHierarchy,
                                          df,
                                          window_size,
                                          power_treshold,
                                          min_frequency,
                                          max_freq,
                                          verbose
                                         )

        return df, final_id
    end
    function _compile_FUNDHierarchy(sliceHierarchy::SLICEHierarchy, filepath::String,  window_size::Float64, power_treshold::Float64, slice_power_treshold::Float64, top::Int64 = 1, do_per_slide::Bool = true, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency, verbose::Bool = false)
        """
        `FUNDHierarchy` is the constructor of the FUNDHiarcy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - sliceHierarchy:        The SLICEHiarcy.
        - filepath:              The filepath to the PAIRHiarcy.
        - window_size:           The window size to look at.
        - power_treshold:        The power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  The slice power treshold that needs to be crossed in order to count the resonance.
        - top:                   `top = 1`\tThe top of the hierarchy.
        - do_per_slide:          `do_per_slide = true`\tWhether or not to do per slide.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.
        - verbose:               `verbose = false`\tWhether to print the progress or not.

        # Returns

        - A new FUNDHiarcy.
        """

        pairHierarchy = sliceHierarchy.pairHierarchy                                     # Get information from which the fundamentals will be calculated.
        power_per_slice = sliceHierarchy.slice_power
        
        data = DataFrame()    
        full_data_set = DataFrame()                                                      # Creation of bins into which the data will be stored.
        slices_kicked = []
        pairs = pairHierarchy.data

        read_fundamental_file, fundamental_file_path = check_if_constituent_exists(      # Check if the constituent already exists. If so and we don't need to over write it, just read it. 
                                                                                   filepath,
                                                                                   "FND",
                                                                                   ""
                                                                                  )

        verbose ? println("Needing to read fundamental file:\t$read_fundamental_file") : nothing
        
        if read_fundamental_file                                                         # Read the file if allowed.
            full_data_set = DataFrame(CSV.File(fundamental_file_path))
            data = DataFrame()
            
            biggest_power = Dict()                                                       # Dictionary keeping track of the biggest power for each slice.
            
            for fundamental_candidate in eachrow(full_data_set)                          # Run over the entire dataset to find biggest power.
                slice_id = fundamental_candidate.slice_id                                # Get the slice id of the current fundamental.
                biggest_power_for_slice_arr = get(                                       # Get the biggest power for the slice. Default = empty DataFrame and 0.
                                                  biggest_power,
                                                  slice_id,
                                                  [DataFrame(), 0.0]
                                                 )

                biggest_power_for_slice = biggest_power_for_slice_arr[2]
                found_bigger_fundamental = fundamental_candidate.power_sum > biggest_power_for_slice

                !found_bigger_fundamental && continue                                    # If the fundamental is not bigger, we continue.

                fundamental_df = DataFrame(fundamental_candidate)

                biggest_power[slice_id] = [                                              # Update the biggest power for the slice.
                                           fundamental_df,
                                           fundamental_candidate.power_sum
                                          ]
            end
            for (fundamental_id, fundamental_information) in biggest_power               # Run over each fundamental and add it to the data.
                fundamental_df = fundamental_information[1]

                data = push!(data, fundamental_df)
            end
        else
            if do_per_slide
                latest_id = 0

                for slice in eachrow(power_per_slice)
                    slice_id = slice.slice_id                                            # Get information about the slice.
                    slice_power = slice.slice_power

                    slice_is_silent = slice_power < slice_power_treshold

                    if (!slice_is_silent)                                                # If the slice is not silent we continue.
                        verbose ? println("\tProcessing slice $slice_id\tPower: $slice_power") : nothing

                        pairs_in_slice = get_pairs_in_slice(slice_id, sliceHierarchy)    # Get pairs in the slice.
                        
                        df, latest_id = _compile_FUNDHierarchy_helper(                   # Get the fundamentalness of each pair in the slice.
                                                                      latest_id,
                                                                      pairs_in_slice,
                                                                      sliceHierarchy,
                                                                      window_size,
                                                                      power_treshold,
                                                                      verbose
                                                                     )
                        typeof(df) == Bool && continue                                   # The function will return False if the pair needs to be skipped.

                        df[:, :slice_id] = fill(slice_id, nrow(df))                      # Fill in the slice id for each fundamental-candidate.
                        
                        df = get_pairs_in_range(df, min_frequency, max_frequency)        # Filter fundamental candidates to those in a range.
                        
                        size_of_df = size(df)[1]
                        are_fundamental_candidates = size_of_df > 0

                        !are_fundamental_candidates && continue                          # If there are no fundamental candidates we continue.

                        sort!(df, :power_sum, rev = true)                                # Sort on power_sum and take the biggest one = measure of fundamentalness.
                        fll = copy(df)
                        df  = first(df, 1)

                        append!(full_data_set, fll)
                        append!(data, df)
                    else
                        push!(slices_kicked, slice_id)
                    end
                end

                verbose ? println("Kicked slices:\n$slices_kicked") : nothing
            else
                max_freq = maximum(pairs.frequency)                                              # Get the max frequency to know where to stop.
                data = _compile_FUNDHierarchy_helper(
                                                     pairs,
                                                     max_freq,
                                                     window_size,
                                                     power_treshold,
                                                     amplitude_boost
                                                    )
            end
            
            sort!(data, :onset)                                                          # Sort on onset to follow the audio-file.
            sort!(full_data_set, :onset)

            data = _check_fundamentals_compress(
                                                pairs,
                                                sliceHierarchy,
                                                full_data_set,
                                                window_size,
                                                power_treshold,
                                                min_frequency,
                                                max_frequency,
                                                verbose
                                               )
            
            data[:, :min_freq] = fill(min_frequency, nrow(data))                         # Add min & max frequency to dataframe for futher analysis.
            data[:, :max_freq] = fill(max_frequency, nrow(data))
            full_data_set[:, :min_freq] = fill(min_frequency, nrow(full_data_set))
            full_data_set[:, :max_freq] = fill(max_frequency, nrow(full_data_set))
            full_data_set[:, :window_size] = fill(window_size, nrow(full_data_set))
            
            CSV.write(fundamental_file_path, full_data_set)                              # Write to CSV-file for easier access.
        end

        return data
    end

    FUNDHierarchy(filepath::String, top::Int64 = 1, window_size::Float64 = 0.1, power_treshold::Float64 = -Inf, slice_power_treshold::Float64 = -Inf,  do_per_slide::Bool = true, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency) = begin
        """
        `FUNDHierarchy` contains the fundamental harmonics of the resonances.

        # Arguments:

        - filepath:              The filepath to the CSV-file.
        - top:                   `top = 1`\tThe top of the hierarchy.
        - window_size:           `window_size = 0.1`\tThe window size in frequency.
        - power_treshold:        `power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  `slice_power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - do_per_slide:          `do_per_slide = true`\tWhether or not to do the analysis per slide.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.


        # Returns:

        - FUNDHierarchy:         The fundamental harmonics of the resonances.
        """

        sliceHierarchy = SLICEHierarchy(filepath)
        verbose = false

        data = _compile_FUNDHierarchy(
                                      sliceHierarchy,
                                      filepath,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      top,
                                      do_per_slide,
                                      min_frequency,
                                      max_frequency,
                                      verbose
                                     )

        
        new(data, sliceHierarchy)
    end
    FUNDHierarchy(SLICEHierarchy::SLICEHierarchy, filepath::String, top::Int64 = 1, window_size::Float64 = 0.1, power_treshold::Float64 = -Inf, slice_power_treshold::Float64 = -Inf,  do_per_slide::Bool = true, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency) = begin
        """
        `FUNDHierarchy` contains the fundamental harmonics of the resonances.

        # Arguments:

        - SLICEHierarchy:        The SLICEHiarcy.
        - filepath:              The filepath to the CSV-file.
        - top:                   `top = 1`\tThe top of the hierarchy.
        - window_size:           `window_size = 0.1`\tThe window size in frequency.
        - power_treshold:        `power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  `slice_power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - do_per_slide:          `do_per_slide = true`\tWhether or not to do the analysis per slide.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.

        # Returns:

        - FUNDHierarchy:         The fundamental harmonics of the resonances.
        """

        verbose = false

        data = _compile_FUNDHierarchy(
                                      SLICEHierarchy,
                                      filepath,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      top,
                                      do_per_slide,
                                      min_frequency,
                                      max_frequency,
                                      verbose
                                     )

        new(data, SLICEHierarchy)
    end
end

struct HARMHierarchy <: Hierarchy 
    """
    `HARMHierarchy` contains the harmonics of the resonances.

    ---

    - `data::DataFrame`:             The DataFrame to be used as Harmonic-Constituent.
    - `fundhierarchy::FUNDHierarchy`:  The fundamental harmonics of the resonances.
    """

    data::DataFrame
    fundhierarchy::FUNDHierarchy

    function _compile_HARMHierarchy_helper(fundamentals::DataFrame,  pairs::DataFrame, max_freq::Float64, window_size::Float64, power_treshold::Float64, verbose::Bool = false)
        """
        `_compile_HARMHierarchy_helper` is a helper function for `_compile_HARMHierarchy`.
        It will run over the pairs and find the HARMS.

        # Arguments

        - fundamentals:    The fundamentals to run over.
        - pairs:           The from which the harmonics will be taken.
        - max_freq:        The maximum frequency to look at.
        - window_size:     The window size to look at.
        - power_treshold:  The power treshold that needs to be crossed in order to count the resonance.
        - verbose:         `verbose = false`\tWhether or not to print the progress.

        # Returns

        - A DataFrame with the HARMS.
        """

        data  = DataFrame()
        N =  4

        for fundamental in eachrow(fundamentals)
            frequency = fundamental.frequency
            verbose ? println("Processing fundamental $i\t$frequency Hz") : nothing
            
            fundamental_id = fundamental.id
            pair_id = fundamental.pair_id

            harmonics = DataFrame()

            harmonics_dict, frequencies_to_check = get_harmonics(
                                                                 pairs,
                                                                 pair_id,
                                                                 power_treshold,
                                                                 window_size,
                                                                 N,
                                                                 max_freq,
                                                                 frequency
                                                                )

            for (harmonic, pairs_df) in harmonics_dict
                harmonic_freq = frequencies_to_check[harmonic]                       # Get the goal frequency.

                closest_pair = DataFrame()
                delta_freq = Inf

                for p in eachrow(pairs_df)                                           # Run over the pairs of this harmonic.
                    frq = p.frequency
                    local_delta = abs(frq - harmonic_freq)                           # Get the difference to the goal frequency.

                    local_delta >= delta_freq && continue

                    closest_pair = DataFrame(p)                                       # Get the closest pair.
                end

                df = copy(closest_pair)
                df[!, :harmonic] = fill(harmonic, nrow(df))
                append!(harmonics, df)
            end
            
            harmonics[!, :fundamental_id] = fill(fundamental_id, nrow(harmonics))
            harmonics[!, :slice_id] = fill(fundamental.slice_id, nrow(harmonics))

            append!(data, harmonics)
        end

        return data
    end
    function _compile_HARMHierarchy(fundhierarchy::FUNDHierarchy, filepath::String, window_size::Float64, power_treshold::Float64, slice_power_treshold::Float64, top::Int64 = 1, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency, verbose::Bool = false)
        """
        `FUNDHierarchy` is the constructor of the FUNDHiarcy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - fundhierarchy:         The FUNDHiarcy.
        - filepath:              The filepath to the PAIRHiarcy.
        - window_size:           The window size to look at.
        - power_treshold:        The power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  The slice power treshold that needs to be crossed in order to count the resonance.
        - top:                   `top = 1`\tThe top of the hierarchy.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.
        - verbose:               `verbose = false`\tWhether or not to print the progress.

        # Returns

        - A new FUNDHiarcy.
        """

        sliceHierarchy = fundhierarchy.SLICEHierarchy
        pairHierarchy = sliceHierarchy.pairHierarchy
        pairs = pairHierarchy.data
        fundamentals = fundhierarchy.data
        data_output = DataFrame()

        read_harmonic_file, harmonic_file_path = check_if_constituent_exists(filepath, "HARM", "")
    
        if read_harmonic_file
            data = DataFrame(CSV.File(harmonic_file_path))
        else
            output = DataFrame()
            max_freq = maximum(pairs.frequency)                                              # Get the max frequency to know where to stop.

            d = _compile_HARMHierarchy_helper(
                                            fundamentals,
                                            pairs,
                                            max_freq,
                                            window_size,
                                            power_treshold,
                                            verbose
                                            )


            append!(data_output, d)

            for (i, harmonics_resonance) in enumerate(eachrow(data_output))                  # Run over the found harmonics.
                pair_id = harmonics_resonance.id                                             # Get the actual harmonics-information.
                fundamental_id = harmonics_resonance.fundamental_id
                frequency = harmonics_resonance.frequency
                power = harmonics_resonance.power
                slice_id = harmonics_resonance.slice_id
                harmonic = harmonics_resonance.harmonic
                onset = harmonics_resonance.onset

                df = DataFrame(                                                              # Add the harmonics-information to the DataFrame.
                                pair_id = pair_id,
                                fundamental_id = fundamental_id,
                                frequency = frequency,
                                power = power,
                                slice_id = slice_id,
                                harmonic_frequency = harmonic,
                                onset = onset,
                                id = i
                                )

                append!(output, df)
            end

            data = output

            CSV.write(harmonic_file_path, data)                                              # Save the harmonics.
        end

        return data
    end

    HARMHierarchy(filepath::String, top::Int64 = 1, window_size::Float64 = 0.1, power_treshold::Float64 = -Inf, slice_power_treshold::Float64 = -Inf, do_per_slide::Bool = true, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency) = begin
        """
        `HARMHierarchy` contains the harmonics of the resonances.

        # Arguments:

        - filepath:              The filepath to the CSV-file.
        - window_size:           `window_size = 0.1`\tThe window size in frequency.
        - power_treshold:        `power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  `slice_power_treshold = -Inf`\tThe slice power treshold that needs to be crossed in order to count the resonance.
        - do_per_slide:          `do_per_slide = true`\tWhether or not to do the analysis per slide.
        - top:                   `top = 1`\tThe top of the hierarchy.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.


    
        # Returns:

        - FUNDHierarchy:         The fundamental harmonics of the resonances.
        """

        fundHierarchy = FUNDHierarchy(
                                      filepath,
                                      top,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      do_per_slide,
                                      min_frequency,
                                      max_frequency
                                     )
        
        data = _compile_HARMHierarchy(
                                      fundHierarchy,
                                      filepath,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      top,
                                      min_frequency,
                                      max_frequency,
                                      false
                                     )
        
        
        new(data, fundHierarchy)
    end
    HARMHierarchy(fundhierarchy::FUNDHierarchy, filepath::String, top::Int64 = 1, window_size::Float64 = 0.1, power_treshold::Float64 = -Inf, slice_power_treshold::Float64 = -Inf, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency) = begin
        """
        `HARMHierarchy` contains the harmonics of the resonances.

        # Arguments:

        - fundhierarchy:         The fundamental harmonics.
        - filepath:              The filepath to the CSV-file.
        - window_size:           `window_size = 0.1`\tThe window size in frequency.
        - power_treshold:        `power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  `slice_power_treshold = -Inf`\tThe slice power treshold that needs to be crossed in order to count the resonance.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.

        # Returns:

        - FUNDHierarchy:         The fundamental harmonics of the resonances.
        """

        data = _compile_HARMHierarchy(
                                      fundhierarchy,
                                      filepath,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      min_frequency,
                                      max_frequency
                                     )

        new(data, fundhierarchy)
    end
end

struct FORMHierarchy <: Hierarchy
    """
    `HARMHierarchy` contains the formands of the resonances.
    The formands are the harmonics with the most power.

    ---

    - `data::DataFrame`:               The data to add to.
    - `harmHierarchy::HARMHierarchy`:  The harmonics to run over.
    """

    data::DataFrame
    harmHierarchy::HARMHierarchy

    function _compile_FORMHierarchy_helper(fundamentals::DataFrame, harmonics::DataFrame, slice_id::Int64)
        """
        `_compile_FORMHierarchy_helper` is a helper function for `_compile_FORMHierarchy`.
        It will run over the pairs and find the FORMs.

        ---
        In this case the harmonics are sorted by power and the first two are selected.
        ---

        # Arguments

        - fundamentals:  The fundamental to run over.
        - harmonics:     The harmonics to run over.
        - slice_id:      The slice id.

        # Returns

        - formants:      The formants of the slice.
        """
        
        formants = DataFrame()

        sort!(fundamentals, :slice_id)
        sort!(harmonics, :slice_id)

        for fundamental in eachrow(fundamentals)                                         # Run over each fundamental. SHOULD ONLY BE ONE!
            fundamental_slice_id = fundamental.slice_id

            slice_to_big = fundamental_slice_id > slice_id                               # If the slice is too big stop loop as it will no longer be found. 
            slice_to_big && break

            correct_slice = fundamental_slice_id == slice_id                             # Check if the fundamental is in the correct slice.
            !correct_slice && continue

            fundamental_id = fundamental.id                                              # Get information about the fundamental.
            frequency = fundamental.frequency
            power_sum = fundamental.power_sum
            onset = fundamental.onset
            pair_id = fundamental.pair_id
            harmonic = 0 

            d = DataFrame(                                                               # Set everything in a DataFrame.
                          fundamental_id = fundamental_id,
                          frequency = frequency,
                          power_sum = power_sum,
                          onset = onset,
                          slice_id = slice_id,
                          pair_id = pair_id,
                          harmonic = harmonic
                         )

            append!(formants, d)                                                         # Add to the DataFrame.
        end
        for harmonic in eachrow(harmonics)                                               # Run over each harmonic.
            harmonic_slice_id = harmonic.slice_id

            slice_to_big = harmonic_slice_id > slice_id                                  # If the slice is too big stop loop as it will no longer be found. 
            slice_to_big && break

            correct_slice = harmonic_slice_id == slice_id
            !correct_slice && continue

            fundamental_id = harmonic.fundamental_id                                     # Get information about the harmonic.
            frequency = harmonic.frequency
            power_sum = harmonic.power
            onset = harmonic.onset
            pair_id = harmonic.pair_id
            h = harmonic.harmonic_frequency

            d = DataFrame(                                                               # Set everything in a DataFrame.
                          fundamental_id = fundamental_id,
                          frequency = frequency,                                       
                          power_sum = power_sum,
                          onset = onset,
                          slice_id = slice_id,
                          pair_id = pair_id,
                          harmonic = h
                         )

            append!(formants, d)                                                         # Add to the DataFrame.
        end

        return formants
    end
    function _compile_FORMHierarchy(harmHierarchy::HARMHierarchy, filepath::String, window_size::Float64 = 0.1, power_treshold::Float64 = -Inf, slice_power_treshold::Float64 = -Inf, do_per_slide::Bool = true, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency)
        """
        `FUNDHierarchy` is the constructor of the FUNDHiarcy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - harmHierarchy:         The HARMHiarcy.
        - filepath:              The filepath to the CSV-file.
        - window_size:           `window_size = 0.1`\tThe window size in frequency.
        - power_treshold:        `power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  `slice_power_treshold = -Inf`\tThe slice power treshold that needs to be crossed in order to count the resonance.
        - do_per_slide:          `do_per_slide = true`\tWhether or not to do the analysis per slide.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.

        # Returns

        - A new FUNDHiarcy.
        """

        harmonics = harmHierarchy.data
        sliceHierarchy = harmHierarchy.fundhierarchy.SLICEHierarchy
        slice_power = sliceHierarchy.slice_power
        fundamentals = harmHierarchy.fundhierarchy.data

        data_output = DataFrame()
        data = DataFrame()

        read_formand_file, formand_file_path = check_if_constituent_exists(              # Check if the formand file exists and it does not need to be overwritten.
                                                                           filepath,
                                                                           "FORM",
                                                                           ""
                                                                          )

        if read_formand_file                                                             # If the formand file exists and we can just read it, read it.
            data = DataFrame(CSV.File(formand_file_path))
        else                                                                             # If the formand file does not exist, create it.
            if do_per_slide
                output = DataFrame()
                slices_kicked = []

                for slice in eachrow(slice_power)                                        # Run over the slices.
                    power_slice = slice.slice_power
                    slice_is_silent  = power_slice < slice_power_treshold                # Check if the slice is silent.
                    slice_id = slice.slice_id

                    if (!slice_is_silent)  
                        d = _compile_FORMHierarchy_helper(
                                                          fundamentals,
                                                          harmonics,
                                                          slice_id
                                                         )
                        there_are_formants = size(d)[1] > 0

                        !there_are_formants && continue                                  # If there are no harmonics/fundamentals skip it.
                        
                        data_sorted = sort(d, :power_sum, rev = true)                    # Get the actual four first formant.
                        data_sorted = sort(data_sorted, :frequency)
                        d = first(data_sorted, 4)
                        d[!, :fi] = 1:nrow(d)
                        append!(data_output, d)
                    else
                        push!(slices_kicked, slice_id)
                    end
                end

                for (i, formands_resonance) in enumerate(eachrow(data_output))           # Run over found formants and add them to the DataFrame.
                    pair_id = formands_resonance.pair_id                                 # Get the actual formant-information.
                    fundamental_id = formands_resonance.fundamental_id
                    frequency = formands_resonance.frequency
                    power = formands_resonance.power_sum
                    slice_id = formands_resonance.slice_id
                    harmonic = formands_resonance.harmonic
                    onset = formands_resonance.onset

                    df = DataFrame(                                                      # Add the formant-information to the DataFrame.
                                   pair_id = pair_id,
                                   fudamental_id = fundamental_id,
                                   frequency = frequency,
                                   harmonic = harmonic,
                                   power_sum = power,
                                   slice_id = slice_id,
                                   onset = onset,
                                   id = i
                                  )

                    append!(output, df)
                end

                data = output
            else
                data = _compile_FORMHierarchy_helper(
                                                    harmonics,
                                                    data
                                                    )
                
                sort!(data, :power, rev = true)
            end

            data[:, :min_freq] = fill(min_frequency, nrow(data))
            data[:, :max_freq] = fill(max_frequency, nrow(data))
            data[:, :window_size] = fill(window_size, nrow(data))

            CSV.write(formand_file_path, data)
        end
        return data
    end

    FORMHierarchy(filepath::String, top::Int64 = 1, window_size::Float64 = 0.1, power_treshold::Float64 = -Inf, slice_power_treshold::Float64 = -Inf, do_per_slide::Bool = true, min_frequency::Float64 = minimal_human_frequency, max_frequency::Float64 = maximal_human_frequency) = begin
        """
        `FORMHierarchy` contains the formands of the resonances.

        # Arguments:

        - filepath:              The filepath to the CSV-file.
        - window_size:           `window_size = 0.1`\tThe window size in frequency.
        - power_treshold:        `power_treshold = -Inf`\tThe power treshold that needs to be crossed in order to count the resonance.
        - slice_power_treshold:  `slice_power_treshold = -Inf`\tThe slice power treshold that needs to be crossed in order to count the resonance.
        - do_per_slide:          `do_per_slide = true`\tWhether or not to do the analysis per slide.
        - top:                   `top = 1`\tThe top of the hierarchy.
        - min_frequency:         `min_frequency = minimal_human_frequency`\tThe minimum frequency.
        - max_frequency:         `max_frequency = maximal_human_frequency`\tThe maximum frequency.

        # Returns:

        - FUNDHierarchy:         The fundamental harmonics of the resonances.
        """

        harmHierarchy = HARMHierarchy(
                                      filepath,
                                      top,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      do_per_slide,
                                      min_frequency,
                                      max_frequency
                                     )
        
        data = _compile_FORMHierarchy(
                                      harmHierarchy,
                                      filepath,
                                      window_size,
                                      power_treshold,
                                      slice_power_treshold,
                                      do_per_slide,
                                      min_frequency,
                                      max_frequency
                                     )
        
        new(data, harmHierarchy)
    end
end
# >>>>>>>>>> END FORMAND hierarchy <<<<<<<<<<

# >>>>>>>>>>   SENTENCE hierarchy   <<<<<<<<<<
struct PHONEMEHierarchy <: Hierarchy
    """
    `PHONEMEHierarchy` contains the phonemes.
    
    ---
    
    - `data::DataFrame`:               The DataFrame to be used as Phoneme-Constituent.
    - `data_to_pairs::DataFrame`:      The JOIN-TABLE to lnk the pairs & phonemes.
    - `pairHierarchy::PAIRHierarchy`:  The PAIRHierarchy the phonemes are based on.
    - `sample_rate::Int64`:            The sample rate of the recording.
    """

    data::DataFrame
    data_to_pairs::DataFrame                                                             # Used as JOIN-TABLE to pair the pairs & phonemes.
    pairHierarchy::PAIRHierarchy                                                         # In order to have access to the PAIRHierarchy.
    sample_rate::Int64

    function _compile_PHONEMEHierarchy(pairHierarchy::PAIRHierarchy, meta_filepath::String, filepath::String)
        """
        `_compile_PHONEMEHierarchy` is a helper function for the PHONEMEHierarchy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Phoneme-Constituent.

        # Arguments

        - pairHierarchy:  The PAIRHiarcy.
        - meta_filepath:  The filepath to the meta data CSV-file, used to link phoneme-data to pair information.

        # Returns

        - data:           The Phoneme DataFrame.
        - data_to_pairs:  The JOIN-TABLE to pair the pairs & phonemes.
        """

        pairs = pairHierarchy.data
        meta_dataset = DataFrame(CSV.File(meta_filepath))                                # Get the meta data of the dataset.
        sample_rate =  pairs[1, :sample_rate]

        data = DataFrame()
        data_to_pairs = DataFrame()

        read_phoneme_file, phoneme_file_path = check_if_constituent_exists(
                                                                           filepath,
                                                                           "PHO",
                                                                           "PAIR"
                                                                          )
        phoneme_to_pair_path = make_to_filepath(phoneme_file_path, "PAIR")

        if read_phoneme_file
            data = DataFrame(CSV.File(phoneme_file_path))
            data_to_pairs = DataFrame(CSV.File(phoneme_to_pair_path))
        else
            for (i, meta_phoneme) in enumerate(eachrow(meta_dataset))                        # Run over the meta data & get all information.
                label = meta_phoneme.content_PHN
                onset = meta_phoneme.start_index_PHN / sample_rate
                end_phn = meta_phoneme.end_index_PHN / sample_rate
                duration = end_phn - onset
                index = i

                if sample_rate == 1
                    sample_rate = pairHierarchy.sample_rate
                end

                pairs_in_duration = filter(:onset => o -> o >= onset, pairs)                 # Filter the pairs so only the pairs in the phoneme are looked at.
                pairs_in_duration = filter(
                                           :duration => o -> o <= duration,
                                           pairs_in_duration
                                          )

                for pair in eachrow(pairs_in_duration)                                       # Run over the pairs in the phoneme & add ID to the ID-list.
                    pair_id = pair.id
                    d = DataFrame(pair_id = pair_id, id = index)                             # Add the pair ID to the JOIN-TABLE.

                    append!(data_to_pairs, d)
                end

                df = DataFrame(
                            label = label,
                            onset = onset,
                            duration = duration,
                            id = index
                            )

                append!(data, df)
            end

            CSV.write(phoneme_file_path, data)
            CSV.write(phoneme_to_pair_path, data_to_pairs)
        end

        return data, data_to_pairs, sample_rate
    end

    PHONEMEHierarchy(filepath::String, meta_filepath::String) = begin
        """
        `PHONEMEHierarchy` is the constructor of the PHONEMEHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Phoneme-Constituent.

        # Arguments

        - filepath:       The filepath to the CSV-file.
        - meta_filepath:  The filepath to the meta data CSV-file.
        - filepath:       The filepath to the CSV-file.

        # Returns

        - A new PHONEMEHierarchy.
        """

        pairsHierarchy = PAIRHierarchy(filepath)

        data, data_to_pairs, sample_rate = _compile_PHONEMEHierarchy(
                                                                     pairsHierarchy,
                                                                     meta_filepath,
                                                                     filepath
                                                                    )        

        return new(data, data_to_pairs, pairsHierarchy, sample_rate)
    end
    PHONEMEHierarchy(pairsHierarchy::PAIRHierarchy, meta_filepath::String, filepath::String) = begin
        """
        ``PHONEMEHierarchy`` is the constructor of the PHONEMEHierarchy.
        It will receive a PAIRHiarcy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - pairsHierarchy:  The PAIRHiarcy.
        - meta_filepath:   The filepath to the meta data CSV-file.
        - filepath:        The filepath to the CSV-file.

        # Returns

        - A new PHONEMEHierarchy.
        """

        data, data_to_pairs, sample_rate = _compile_PHONEMEHierarchy(
                                                                     pairsHierarchy,
                                                                     meta_filepath,
                                                                     filepath
                                                                    )        

        return new(data, data_to_pairs, pairsHierarchy, sample_rate)
    end
end

struct SYLLABLEHiararchy <: Hierarchy
    """
    `SYLLABLEHiararchy` is a DataFrame to be used as Syllable-Constituent.

    ---

    - data::DataFrame`:                     The DataFrame to be used as Syllable-Constituent.
    - phonemeHierarchy::PHONEMEHierarchy`:  The PHONEMEHierarchy the Syllables are based on.
    - sample_rate::Int64`:                  The sample rate of the recording.
    """

    data::DataFrame
    phonemeHierarchy::PHONEMEHierarchy                                                   # In order to have access to the PHONEMEHierarchy.
    sample_rate::Int64

    function _compile_SYLLABLEHiararchy(phonemeHierarchy::PHONEMEHierarchy, filepath::String)
        """
        `_compile_SYLLABLEHiararchy` is a helper function for the SYLLABLEHiararchy.
        It will read a phonemeHierarchy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - phonemeHierarchy:  The PHONEMEHierarchy.
        - filepath:          The filepath to the CSV-file.

        # Returns

        - data:              The Syllable DataFrame.
        """

        # TODO: TOCHCK: How do phonemes from Syllables?.
        phonemes = phonemeHierarchy.data

        data = DataFrame()

        read_syllable_file, syllable_file_path = check_if_constituent_exists(
                                                                             filepath,
                                                                             "SYL",
                                                                             ""
                                                                            )
        
        if read_syllable_file
            data = CSV.read(syllable_file_path, DataFrame)
        else
            for (i, phoneme) in enumerate(eachrow(phonemes))                                 # RN: Run over phonems & take them literally over as Syllables.
                index = i
                phoneme_id = phoneme.id

                df = DataFrame(phoneme_id = phoneme_id, id = index)
                append!(data, df)
            end

            CSV.write(syllable_file_path, data)
        end 

        return data
    end

    SYLLABLEHiararchy(filepath::String, meta_filepath::String) = begin
        """
        `SYLLABLEHiararchy` is the constructor of the SYLLABLEHiararchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - filepath:       The filepath to the CSV-file.
        - meta_filepath:  The filepath to the meta data CSV-file.

        # Returns

        - A new SYLLABLEHiararchy.
        """

        phonemeHierarchy  = PHONEMEHierarchy(filepath, meta_filepath)
        sample_rate = phonemeHierarchy.sample_rate

        data = _compile_SYLLABLEHiararchy(phonemeHierarchy, filepath)       

        return new(data, phonemeHierarchy, sample_rate)
    end
    SYLLABLEHiararchy(phonemeHierarchy::PHONEMEHierarchy, filepath::String) = begin
        """
        `SYLLABLEHiararchy` is the constructor of the SYLLABLEHiararchy.
        It will receive a PHONEMEHierarchy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - phonemeHierarchy:  The PHONEMEHierarchy.  
        - filepath:          The filepath to the CSV-file.

        # Returns

        - A new SYLLABLEHiararchy.
        """

        sample_rate = phonemeHierarchy.sample_rate
        data = _compile_SYLLABLEHiararchy(phonemeHierarchy, filepath)       

        return new(data, phonemeHierarchy, sample_rate)
    end
end

struct WORDHierarchy <: Hierarchy
    """
    `WORDHierarchy` is a DataFrame to be used as Word-Constituent.

    ---

    - `data::DataFrame`:                       The DataFrame to be used as Word-Constituent.
    - `data_to_syllables::DataFrame`:          Used as JOIN-TABLE to pair the Syllables & words.
    - `syllableHierarchy::SYLLABLEHiararchy`:  In order to have access to the SYLLABLEHiararchy.
    - `sample_rate::Int64`:                    The sample rate of the recording.
    """

    data::DataFrame
    data_to_syllables::DataFrame                                                         # Used as JOIN-TABLE to pair the Syllables & words.
    syllableHierarchy::SYLLABLEHiararchy                                                 # In order to have access to the SYLLABLEHiararchy.
    
    function _compile_WORDHierarchy(syllableHierarchy::SYLLABLEHiararchy, word_meta_filepath::String, filepath::String)
        """
        `_compile_WORDHierarchy` is a helper function for the WORDHierarchy.
        It will read a SYLLABLEHiararchy and compile it into a DataFrame to be used as Constituent.

        # Arguments

        - syllableHierarchy:   The SYLLABLEHiararchy.
        - word_meta_filepath:  The filepath to the meta data CSV-file.
        - filepath:            The filepath to the CSV-file.

        # Returns

        - data:                The Word DataFrame.
        """

        syllables = syllableHierarchy.data
        phonemes = syllableHierarchy.phonemeHierarchy.data
        meta_dataset = DataFrame(CSV.File(word_meta_filepath))
        sample_rate = syllableHierarchy.sample_rate

        data = DataFrame()
        data_to_syllables = DataFrame()

        read_word_file, word_file_path = check_if_constituent_exists(
                                                                     filepath,
                                                                     "WRD",
                                                                     "SYL"
                                                                    )
        word_to_syllable_file = make_to_filepath(word_file_path, "SYL")
        
        if read_word_file
            data = CSV.read(word_file_path, DataFrame)
            data_to_syllables = CSV.read(word_to_syllable_file, DataFrame)
        else
            for (i, meta_word) in enumerate(eachrow(meta_dataset))                           # Run over the meta data & get all information.
                label = meta_word.content_WRD
                onset = meta_word.start_index_WRD / sample_rate
                end_word = meta_word.end_index_WRD / sample_rate
                duration = end_word - onset
                index = i

                # TODO: Do this directly with the syllables instead of the phonemes.
                phonemes_in_duration = filter(:onset => o -> o >= onset, phonemes)           # Filter the phonems to only look at those in the word.
                phonemes_in_duration = filter(
                                            :duration => o -> o <= duration,
                                            phonemes_in_duration
                                            )
                phonemes_ids_in_duration = phonemes_in_duration.id                           # Get the IDs of the phonemes in the word.
                syllables_in_duration = filter(                                              # Get the actual syllables in the duration.
                                            :phoneme_id => o -> o in phonemes_ids_in_duration,
                                            syllables
                                            )

                for syllable in eachrow(syllables_in_duration)                               # Run over the Syllables in the word & add ID to the ID-list.
                    syllable_id = syllable.id

                    d = DataFrame(syllable_id = syllable_id, id = index)                     # Add the Syllable ID to the JOIN-TABLE.
                    append!(data_to_syllables, d)
                end

                df = DataFrame(
                            label = label,
                            onset = onset,
                            duration = duration,
                            id = index
                            )

                append!(data, df)
            end

            CSV.write(word_file_path, data)
            CSV.write(word_to_syllable_file, data_to_syllables)
        end

        return data, data_to_syllables
    end

    WORDHierarchy(filepath::String, phoneme_meta_filepath::String, word_meta_filepath::String) = begin
        """
        `WORDHierarchy` is the constructor of the WORDHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Word-Constituent.

        # Arguments

        - filepath:                 The filepath to the CSV-file.
        - phoneme_meta_filepath:    The filepath to the meta data CSV-file.
        - word_meta_filepath:       The filepath to the meta data CSV-file.

        # Returns

        - A new WORDHierarchy.
        """

        syllableHierarchy = SYLLABLEHiararchy(filepath, phoneme_meta_filepath)

        data, data_to_syllables = _compile_WORDHierarchy(
                                                         syllableHierarchy,
                                                         word_meta_filepath,
                                                         filepath
                                                        )

        return new(data, data_to_syllables, syllableHierarchy)
    end
    WORDHierarchy(syllableHierarchy::SYLLABLEHiararchy, word_meta_filepath::String, filepath::String) = begin
        """
        `WORDHierarchy` is the constructor of the WORDHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Word-Constituent.

        # Arguments

        - syllableHierarchy:   The SYLLABLEHiararchy.
        - word_meta_filepath:  The filepath to the meta data CSV-file.
        - filepath:            The filepath to the CSV-file.

        # Returns

        - A new WORDHierarchy.
        """

        data, data_to_syllables = _compile_WORDHierarchy(
                                                         syllableHierarchy,
                                                         word_meta_filepath,
                                                         filepath
                                                        )

        return new(data, data_to_syllables, syllableHierarchy)
    end
end

struct SENTHierarchy <: Hierarchy
    """
    `SENTHiararchy` is a DataFrame to be used as Constituent.
    
    # Arguments:
    
    - `data::DataFrame`:                The DataFrame to be used as Constituent.
    - `data_to_words::DataFrame`:       The DataFrame to be used as Constituent.
    - `wordHierarchy::WORDHierarchy`:   The WORDHiarcy.
    """

    data::DataFrame
    data_to_words::DataFrame
    wordHierarchy::WORDHierarchy

    function _compile_SENTHierarchy(wordHierarchy::WORDHierarchy, filepath::String, index::Integer = 0)
        """
        `_compile_SENTHierarchy` is a helper function for the SENTHiararchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments:

        - wordHierarchy:  The WORDHiarcy.
        - filepath:       The filepath to the CSV-file.
        - index:          `index = 0`\tThe index of the sentence.

        # Returns:

        - data:           The DataFrame to be used as Constituent.
        - data_to_words:  The DataFrame to be used as Constituent.
        """

        words = wordHierarchy.data

        data = DataFrame()
        data_to_words = DataFrame()

        read_SENT_file, SENT_file_path = check_if_constituent_exists(  
                                                                     filepath,
                                                                     "SENT",
                                                                     "WRD"
                                                                    )
        SENT_to_word_path = make_to_filepath(SENT_file_path, "WRD")

        if read_SENT_file
            data = CSV.read(SENT_file_path, DataFrame)
            data_to_words = CSV.read(SENT_to_word_path, DataFrame)
        else
            for word in eachrow(words)
                word_id = word.id

                d = DataFrame(word_id = word_id, id = index)                     # Add the Word ID to the JOIN-TABLE.

                append!(data_to_words, d)
            end

            df = DataFrame(id = index)
            append!(data, df)
            
            CSV.write(SENT_file_path, data)
            CSV.write(SENT_to_word_path, data_to_words)
        end

        return data, data_to_words
    end

    SENTHierarchy(filepath::String, phoneme_meta_filepath::String, word_meta_filepath::String, index::Integer = 0) = begin
        """
        `SENTHierarchy` is the constructor of the SENTHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments:

        - filepath:               The filepath to the CSV-file.
        - phoneme_meta_filepath:  The filepath to the CSV-file.
        - word_meta_filepath:     The filepath to the CSV-file.
        - index:                  `index = 0`\tThe index of the sentence.

        # Returns:

        - SENTHierarchy:          The SENTHiararchy.
        """

        wordHierarchy = WORDHierarchy(
                                      filepath,
                                      phoneme_meta_filepath,
                                      word_meta_filepath
                                     )
        data, data_to_words = _compile_SENTHierarchy(wordHierarchy, filepath, index)

        return new(data, data_to_words, wordHierarchy)
    end
    SENTHierarchy(wordHierarchy::WORDHierarchy, filepath::String, index::Integer = 0) = begin
        """
        `SENTHierarchy` is the constructor of the SENTHierarchy.
        It will read a CSV-file and compile it into a DataFrame to be used as Constituent.

        # Arguments:

        - wordHierarchy:  The WORDHiarcy.
        - filepath:       The filepath to the CSV-file.
        - index:          `index = 0`\tThe index of the sentence.

        # Returns:

        - SENTHierarchy:  The SENTHiararchy.
        """

        data, data_to_words = _compile_SENTHierarchy(wordHierarchy, filepath, index)

        return new(data, data_to_words, wordHierarchy)
    end
end
# >>>>>>>>>> END SENTENCE hierarchy <<<<<<<<<<

# >>>>>>>>>>   GET SUB   <<<<<<<<<<
make_resonance_in_time(t::Float64, resonance::DataFrame) = begin
    """
    `make_resonance_in_time` returns the resonance in the time domain.

    # Arguments

    - t:          The time.
    - resonance:  The resonance in the form of a dataframe.

    # Returns

    - output:     The resonance in the time domain.
    """

    i = Complex(0, 1)
    d = resonance[!, :d][1]                                                              # Complex Amplitude.
    w = resonance[!, :w][1]                                                              # Complex Frequency containing decay in Imaginary part.

    d = turn_string_into_compex(d)
    w = turn_string_into_compex(w)

    output = d * exp(-i * w * t)                                                         # Resonance in the time domain.

    return output
end
get_resonances_in_pair(pair_id::Int, drsHierarchy::ResonanceHierarchy, pairHierarchy::PAIRHierarchy) = begin
    """
    `` returns all the resonances in a pair.

    # Arguments

    - pair_id:            The id of the pair.
    - drsHierarchy:       The DRSHierarchy.
    - pairHierarchy:      The PAIRHierarchy. 

    # Returns

    - output_resonances:  A DataFrame containing all the resonances in the pair.
    """


    resonances_in_pair = []
    resonance_ids_in_pair = DataFrame()
    resonances = drsHierarchy.data
    data_to_resonances = pairHierarchy.data_to_resonances

    resonances_in_pair = filter(                                                     # Filter to get the ids of the resonances in the pair.
                                :pair_id => pid -> pid == pair_id,
                                data_to_resonances
                                )
    resonance_ids_in_pair = unique(resonances_in_pair[:, :resonance_id])
    output_resonances = DataFrame()

    for resonance in eachrow(resonances)                                             # Run over the DRSHierarchy & get the resonances.
        !(resonance.id in resonance_ids_in_pair) && continue

        push!(output_resonances, resonance)
    end

    return output_resonances
end
get_pairs_in_slice(slice_id::Int, sliceHierarchy::SLICEHierarchy) = begin
    """
    `get_pairs_in_slice` returns all the slices in a pair.

    # Arguments

    - slice_id:        The id of the slice.
    - sliceHierarchy:  The SLICEHiarchy.

    # Returns

    - pairs_in_slice:  The DataFrame containing the pairs in the slice.
    """

    data = sliceHierarchy.data
    pairHierarchy = sliceHierarchy.pairHierarchy
    pairs = pairHierarchy.data

    pairs_in_slice = filter(:id => sid -> sid == slice_id, data)
    pair_ids_in_slice = unique(pairs_in_slice[:, :pair_id])

    pairs_in_slice = filter(:id => pid -> pid in pair_ids_in_slice, pairs)

    return pairs_in_slice
end
# >>>>>>>>>> END GET SUB <<<<<<<<<<
