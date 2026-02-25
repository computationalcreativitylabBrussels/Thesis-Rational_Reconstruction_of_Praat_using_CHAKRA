# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
using Chakra

push!(LOAD_PATH, "./src")
using Resonances
# include("./src/Speech.jl")

using DataFrames
using Pkg
using CSV, DataFrames, JSON

using Speech

include("./Persistence.jl")
using .Persistence
# >>>>>>>>>> END IMPORTS <<<<<<<<<<

# >>>>>>>>>>   CONSTANTS   <<<<<<<<<<
lines = repeat("+", 100)
lines = "\n$lines\n"
data_path = get_data_path()
output_path = get_output_path()
verbose = false
# >>>>>>>>>> END CONSTANTS <<<<<<<<<<

# >>>>>>>>>>   FUNCTIONS   <<<<<<<<<<
function get_csv_paths(file_name::String, verbose::Bool = false)
    """
    `get_csv_paths` will get the paths to the CSV files for the given file name `file_name`.

    # Arguments

    - file_name:        The name of the file to get the paths for.
    - verbose:          `verbose =  false`\tWhether to print the paths to the CSV files.

    # Returns

    - path_dictionary:  The paths to the CSV files for the given file name `file_name`.
    """
    
    resonance_file_name = file_name * "_base.csv"                                        # The names of the CSV-files.
    phoneme_file_name = file_name * "_PHN.csv"
    word_file_name = file_name * "_WRD.csv"
    fundamental_file_name = file_name * "_FND.csv"

    resonances_path = joinpath(output_path, resonance_file_name)                         # The paths of the CSV-files.
    phonemes_path = joinpath(output_path, phoneme_file_name)
    words_path = joinpath(output_path, word_file_name)
    fundamentals_path = joinpath(output_path, fundamental_file_name)

    paths_dictionary = Dict(                                                             # The dictionary containing the paths.
                            "resonances" => resonances_path,
                            "phonemes" => phonemes_path,
                            "words" => words_path,
                            "fundamentals" => fundamentals_path
                           )

    if verbose                                                                           # If verbose is true, create and print the message.
        msg = "Resonances:\t$(resonances_path)\n"
        msg = "$(msg)Phonemes:\t$(phonemes_path)\n"
        msg = "$(msg)Words:\t\t$(words_path)\n"
        msg = "$(msg)Fundamentals:\t$(fundamentals_path)"

        println("$msg$lines")
    end

    return paths_dictionary
end

function make_SENT_hierarchy(resonances_path::String, phonemes_path::String, words_path::String, fundamentals_path::String,  save::Bool = true, verbose::Bool = false)
    """
    `make_SENT_hierarchy` will make the hiarchies for the given file name `file_name` and print them if `verbose = false`.

    # Arguments

    - resonances_path:    The path to the CSV file for the resonances.
    - phonemes_path:      The path to the CSV file for the phonemes.
    - words_path:         The path to the CSV file for the words.
    - fundamentals_path:  The path to the CSV file for the fundamentals.
    - save:               `save =  true`\tWhether to save the hiarchies.
    - verbose:            `verbose =  false`\tWhether to print the hiarchies.

    # Returns

    - SENT_hierarchy:     The hierarchy for the given file name `file_name`.
    - FUND_hierarchy:     The hierarchy for the given file name `file_name`.
    """

    SENT_hierarchy, FUND_hierarchy = Speech.turn_file_into_chakra(                       # Get the different hierarchies.
                                                                  resonances_path,
                                                                  phonemes_path,
                                                                  words_path,
                                                                 )
    
    return SENT_hierarchy, FUND_hierarchy
end

function make_SENT_hiarchies(file_names::Vector{String}, verbose::Bool = false)
    """
    `make_SENT_hiarchies` will make the hiarchies for the given file names `file_names` and print them if `verbose = false`.

    # Arguments

    - file_names:  The names of the files to make the hiarchies for.
    - verbose:     `verbose =  false`\tWhether to print the hiarchies.

    # Returns

    - Nothing
    """
    
    for file_name in file_names                                                          # Run over each of the files to get the hiarchies.
        if verbose
            println("$lines\n$file_name")
        end
        
        csv_paths_dict = get_csv_paths(file_name, verbose)                               # Get the paths to the CSV files.

        resonances_path = csv_paths_dict["resonances"]
        phonemes_path = csv_paths_dict["phonemes"]
        words_path = csv_paths_dict["words"]
        fundamentals_path = csv_paths_dict["fundamentals"]

        make_SENT_hierarchy(                                                             # Get the hierarchies for the current file.
                            resonances_path,
                            phonemes_path,
                            words_path,
                            fundamentals_path,
                            verbose
                           )
        
        
        if verbose
            println("$lines")
        end
    end
end

function find_fundamentals(file_name::String, verbose::Bool = false)
    """
    `find_fundamentals` will find the fundamentals for the given file name `file_name` and print them if `verbose = false`.

    # Arguments

    - file_name:    The name of the file to find the fundamentals for.
    - verbose:      `verbose =  false`\tWhether to print the fundamentals.

    # Returns

    - Nothing
    """
    
    if verbose
        println("$lines\n$file_name\n$lines")
    end

    path_dictionary = get_csv_paths(file_name, verbose)                                  # Get the paths to the CSV files.

    resonances_path = path_dictionary["resonances"]
    phonemes_path = path_dictionary["phonemes"]
    words_path = path_dictionary["words"]
    fundamentals_path = path_dictionary["fundamentals"]

    
    SENT_Hierarcy, FUND_Hierarchy = make_SENT_hierarchy(                                 # Get the hierarchies for the given file.
                                                        resonances_path,
                                                        phonemes_path,
                                                        words_path,
                                                        fundamentals_path,
                                                        true
                                                       )   
end

function write_indeces_used_to_file(file_paths_used::Vector{String}, indexes_used_path::String)
    """
    `write_indeces_used_to_file` will write the file paths `file_paths_used` to the file `indexes_used_path`.

    # Arguments

    - `file_paths_used`:    The file paths to write to the file.
    - `indexes_used_path`:  The path to the file to write the file paths to.

    # Returns

    - Nothing
    """

    open(indexes_used_path, "w") do f      
        JSON.print(f, file_paths_used)
    end
end
# >>>>>>>>>> END FUNCTIONS <<<<<<<<<<

# >>>>>>>>>>   FILES   <<<<<<<<<<
wav_files_path = joinpath(data_path, "wav_files.txt")

if Persistence.check_file_exists(wav_files_path)                                         # This will check if WAV-files already exists, if so read this.
    file_names = readlines(wav_files_path)
else                                                                                     # Otherwise create it.
    file_names = Persistence.all_files_in_directory(data_path)
    file_names = filter(x -> contains(x, "wav"), file_names)

    file_names_string = join(file_names, "\n")
    Persistence.write_file_names(file_names_string, wav_files_path)
end

original_file_size = size(file_names)[1]

sort!(file_names)
# >>>>>>>>>> END FILES <<<<<<<<<<

# >>>>>>>>>>>   HIARCHIES   <<<<<<<<<<
file_name_set = Set{String}()
do_random = false
index_stop  = 5
do_until = original_file_size
start_at = 1

indexes_used_path = joinpath(output_path, "indexes_used.json")
using_indexes = do_random ? rand(start_at:do_until, index_stop) : []                     # Generating the random indexes to be sampled.
file_paths_used = String[]                                                               # Array in which succesfull completed file paths will be stored.

if do_random
    println("The odds have chosen the following indexes:\n$using_indexes")
end

indeces_to_do = do_random ? using_indexes : start_at:do_until
sort!(indeces_to_do)

for index in indeces_to_do                                                               # Running over the files.
    file_name = file_names[index]

    is_dir = isdir(file_name)

    is_dir && continue                                                                   # Skipping directories

    output = get_output_path(file_name)                                                  # Get the output path

    speaker_base_name = split(file_name, ".")[1]                                         # Get speaker/base name name.
    speaker_base_name = split(speaker_base_name, data_path)[2]
    speaker_base_name = replace(speaker_base_name, "\\" => "/")
    speaker_base_name = split(speaker_base_name, "/")[4:end]
    speaker_base_name = join(speaker_base_name, "/")

    base_already_seen = speaker_base_name in file_name_set                               # Prevent double works.

    base_already_seen && continue

    println("$lines\n\t$index/$original_file_size\t>\t$(file_name)\n$lines")
    push!(file_name_set, speaker_base_name)

    find_fundamentals(output, false)

    push!(file_paths_used, file_name)
    write_indeces_used_to_file(file_paths_used, indexes_used_path)
end
# >>>>>>>>>> END HIARCHIES <<<<<<<<<<

# >>>>>>>>>>   CONSTITUENT   <<<<<<<<<<
# first_sentence = SENT_hierarchy.data[1, :]
# first_sentence_id = first_sentence.id

# sentence_constituent = Resonances.SENT(SENTid(first_sentence_id), SENT_hierarchy)
# >>>>>>>>>> END CONSTITUENT <<<<<<<<<<
