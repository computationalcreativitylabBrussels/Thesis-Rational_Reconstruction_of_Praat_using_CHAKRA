module Persistence
    # >>>>>>>>>>   CONSTANTS   <<<<<<<<<<
    function get_data_path(verbose::Bool = false)
        """
        `get_data_path` will return the datapath for this project.

        # Arguments

        - verbose:    Whether to print the datapath to the console.

        # Returns

        - data_path:  The datapath for this project.
        """

        data_path = abspath(joinpath("..", "Data"))


        if verbose
            println(data_path)
        end

        return data_path
    end

    function get_output_path(verbose::Bool = false)
        """
        `get_output_path` will return the output path for this project.

        # Arguments

        - verbose:      Whether to print the output path to the console.

        # Returns

        - output_path:  The output path for this project.
        """

        data_path = get_data_path()
        output_path = joinpath(data_path, "output")

        if verbose
            println(output_path)
        end

        return output_path
    end
    # >>>>>>>>>> END CONSTANTS <<<<<<<<<<

    # >>>>>>>>>>>   EXISTENCE   <<<<<<<<<<
    function check_file_exists(path::String)
        """
        `check_file_exists` will check if the file at the given path `path` exists.

        # Arguments

        - path:         The path to the file to check.

        # Returns

        - file_exists:  Whether the file at the given path `path` exists.
        """

        dir_exists = isdirpath(path)
        file_exists = isfile(path)

        file_exists  = dir_exists || file_exists

        return file_exists
    end
    # >>>>>>>>>> END EXISTENCE <<<<<<<<<<

    # >>>>>>>>>>>   GET   <<<<<<<<<<
    function all_files_in_directory(path::String)
        """
        `all_files_in_directory` will get the files in the given path `path`.

        # Arguments

        - path:   The path to get the files from.

        # Returns

        - files:  The files in the given path `path`.
        """
        
        files = []

        files_in_dir = readdir(path)

        for file in files_in_dir
            file_path = joinpath(path, file)       

            if isdir(file_path)
                files = vcat(files, all_files_in_directory(file_path))
            else 
                push!(files, file_path)
            end
        end

        return files
    end


    function get_base_file_name(file_path::String)
        """
        `get_base_file_name` will get the base file name from the file path `file_path`.

        # Arguments

        - file_path:       The path to the file.

        # Returns

        - base_file_name:  The base file name from the file path `file_path`.
        """

        base_file_name = basename(file_path)
        base_file_name = split(base_file_name, ".")[1]

        return base_file_name
    end

    function get_file_extension(file_path::String)
        """
        `get_file_extension` will get the file extension from the file path `file_path`.

        # Arguments

        - file_path:  The path to the file.

        # Returns

        - extension:  The file extension from the file path `file_path`.
        """

        extension = splitext(file_path)[2]

        return extension
    end

    function get_path(file_path::String)
        """
        `get_path` will return the path of the given file

        # Arguments

        - file_path:  The path  of the do analyse file.

        # Returns

        - file_path:  The path of the do analyse file.
        """

        file_path = dirname(file_path)

        return file_path
    end

    function get_output_path(file_path::String)
        """
        `get_output_path` will return the output path of the given file

        # Arguments

        - file_path:  The path  of the do analyse file.

        # Returns

        - file_path:  The path of the do analyse file.
        """

        output = file_path
        data_path = get_data_path()
        output_path = get_output_path()

        file_name = get_base_file_name(file_path)                                        # Get base name & clean it up.
        file_name = split(file_name, "-")[1]
        file_name = split(file_name, "_")[1]

        path_no_head = dirname(file_path)                                                # Get path to directory in which file resides.
        path_no_head = replace(path_no_head, ".C" => "C")

        if path_no_head == data_path
            out_path = ""
        else
            out_path = relpath(path_no_head, data_path)
            
            out_path = replace(out_path, "\\TEST" => "")
            out_path = replace(out_path, "\\TRAIN" => "")
            out_path = replace(out_path, "/TEST" => "")
            out_path = replace(out_path, "/TRAIN" => "")
        end
        
        joined_out = joinpath(output_path, out_path)
        joined_out = replace(joined_out, "\\TEST" => "")
        joined_out = replace(joined_out, "\\TRAIN" => "")
        joined_out = replace(joined_out, "output\\output" => "output")

        mkpath(joined_out)                                                               # Make the output directory if it doesn't already exist.

        output = joinpath(joined_out, file_name)                                         # Get the output path

        return output
    end

    function get_partial_path(file_path::String)
        path = get_path(file_path)
        tail_path = split(path, "\\")[9:end]
        path = joinpath(tail_path)

        return path
    end
    # >>>>>>>>>> END GET <<<<<<<<<<

    # >>>>>>>>>>   WRITE   <<<<<<<<<<
    function write_file_names(file_names_string::String, path::String)
        """
        `write_file_names` will write the file names `file_names` to the file `path`.

        # Arguments

        - `file_names_string::String`:  The file names to write.
        - `path::String`:               The path to write the file names to.

        # Returns

        - Nothing
        """

        file_names = split(file_names_string, "\n")

        open(path, "w") do f
            for file_name in file_names
                write(f, "$file_name\n")
            end
        end
    end
    # >>>>>>>>>> END WRITE <<<<<<<<<<

    # >>>>>>>>>>   EXPORT   <<<<<<<<<<
    export get_data_path, get_output_path
    export check_file_exists, all_files_in_directory, get_base_file_name, get_file_extension, get_path, get_output_path, get_partial_path
    # >>>>>>>>>> END EXPORT <<<<<<<<<<
end
