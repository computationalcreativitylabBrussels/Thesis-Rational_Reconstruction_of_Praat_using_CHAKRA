# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
import sys
import os
import pprint
import pandas as pd

import helpers as h

resonance_dir  = "./resonance"

sys.path.append(resonance_dir)
# >>>>>>>>>> END IMPORTS <<<<<<<<<<

# >>>>>>>>>>   PREPARING   <<<<<<<<<<
base_dir = os.path.dirname(os.path.abspath(__file__))
data_path = os.path.join(base_dir, "Data")
output_path = os.path.join(data_path, "output")
data_dic = {}
filename = h.get_file_name(__file__)
# >>>>>>>>>> END PREPARING <<<<<<<<<<

# >>>>>>>>>>   PRINTING   <<<<<<<<<<
def make_list_pretty(input_list: list, inted: int =  0) -> str:
    """
    `make_list_pretty` will make the given list `list` prettier.\n

    ---

    :param input_list:  The list to make prettier.
    :param intend:      `intend =  0`\tThe intend of the list.


    ---

    :returns output:    A string containing the prettier list.
    """
    function_name = h.get_function_name()

    try:
        tab = ""

        for _ in range(inted):
            tab += "  "

        output = f"{tab}[\n"

        for l in input_list:
            if isinstance(l, list):
                output += f"{output}{make_list_pretty(l, inted + 1)}\n"
            else:
                output += f"{tab}  {l}\n"

        output += f"{tab}]"

        return output
    except Exception as e:  
        h.print_errror(filename, function_name, e)
# >>>>>>>>>> END PRINTING <<<<<<<<<<

# >>>>>>>>>>   DIRECTORY CONTENT   <<<<<<<<<<
def create_directory(data_dir_path: str) -> None:
    """
    `create_directory` will create the directory `data_dir_path`.


    ---

    :param data_dir_path:  The path to the directory to create.

    ---

    :returns None:         Creates the directory.
    """

    function_name = h.get_function_name()

    try: 
        if not os.path.exists(data_dir_path):
            os.makedirs(data_dir_path)
    except Exception as e:
        h.print_errror(filename, function_name, e)


def read_directory(data_dir_path: str, data_dic: dict = {}) -> dict[str, list[str]]:
    """
    `read_directory` will read all wav files in the given directory `data_dir_path`.\n

    ---

    :param data_dir_path:  The path to the directory to read.
    :param data_dic:       `data_dic = {}`\tThe dictionary to put the content in.
    
    ---

    :returns data_dic:     The changed dictionary.
    """

    function_name = h.get_function_name()

    try:
        cnt = []

        content = os.listdir(data_dir_path)

        for c in content:
            cnt.append(c)

            new_path = os.path.join(data_dir_path, c)

            if os.path.isdir(new_path):
                read_directory(new_path, data_dic)

        data_dic[data_dir_path] = cnt

        return data_dic

    except Exception as e:
        h.print_errror(filename, function_name, e)


def seperate_on_file_type(data_dic: dict) -> dict[str, dict[str, list[str]]]:
    """
    `seperate_on_file_type` will make dictionaries for each file type.

    ---

    :param data_dic:    The dictionary to put the content in.

    ---

    :returns data_dic:  The changed dictionary.
    """

    function_name = h.get_function_name()

    try:
        for k, v in data_dic.items():
            content = v

            filetype_dict = {
                             "PHN": [],
                             "TXT": [],
                             "WRD": [],
                             "WAV": [],
                             "CSV": [],
                             "ELSE": []
                            }

            for c in content: 
                if c.endswith(".PHN"):
                    filetype_dict["PHN"].append(c)
                elif c.endswith(".TXT"):
                    filetype_dict["TXT"].append(c)
                elif c.endswith(".WRD"):
                    filetype_dict["WRD"].append(c)
                elif (c.endswith(".wav")) or (c.endswith(".WAV")):
                    filetype_dict["WAV"].append(c)
                elif c.endswith(".csv"):
                    filetype_dict["CSV"].append(c)
                else:
                    filetype_dict["ELSE"].append(c)

            data_dic[k] = filetype_dict
    
        return data_dic
    except Exception as e:
        h.print_errror(filename, function_name, e)


def put_in_list(file_type: str, data_dic: dict) -> list[str]:
    """
    `put_in_list` will put the file type in a list.\n

    ---

    :param file_type:  The file type to put in a list.
    :param data_dic:   The dictionary to put the content in.

    ---

    :returns output:   A list of the file type.
    """

    function_name = h.get_function_name()
    output = []    
    try:
        file_type_lower = file_type.lower()

        for k, v in data_dic.items():
            content = v

            if type(content) == dict:
                sub_diretory_list = put_in_list(file_type, content)

                output += sub_diretory_list
            else:
                for file in content:
                    if (file.endswith(f".{file_type_lower}")) or (file.endswith(f".{file_type}")):
                        full_path = os.path.join(k, file)

                        output.append(full_path)
    except Exception as e:
        h.print_errror(filename, function_name, e)

    return output
# >>>>>>>>>> END DIRECTORY CONTENT <<<<<<<<<<

# >>>>>>>>>>   FILE EXISTENSE   <<<<<<<<<<
def check_if_file_exists(file_path: str) -> bool:
    """
    `check_if_file_exists` will check if the file `file_path` exists.

    ---

    :param file_path:  The path to the file to check.

    ---

    :returns exists:   True if the file exists, False otherwise.
    """

    function_name = h.get_function_name()

    try:
        exists = os.path.exists(file_path)

        return exists
    except Exception as e:
        h.print_errror(filename, function_name, e)

def check_for_double_work(file_path_base: str, file_path_extended: str) -> bool:
    """
    `check_for_double_work` will check if the file `file_path_base` and `file_path_extended` exists.

    ---

    :param file_path_base:      The path to the base file.
    :param file_path_extended:  The path to the extended file.

    ---

    :returns double_work:       True if both files exist, False otherwise.
    """

    function_name = h.get_function_name()

    try:
        base_exists : bool = check_if_file_exists(file_path_base)
        extended_exists : bool = check_if_file_exists(file_path_extended)

        double_work = base_exists or extended_exists

        return double_work
    except Exception as e:
        h.print_errror(filename, function_name, e)
# >>>>>>>>>> END FILE EXISTENSE <<<<<<<<<<

# >>>>>>>>>>   WORKING WITH FILES   <<<<<<<<<<
def delete_file(file_path: str) -> None:
    """
    `delete_file` will delete the file `file_path`.

    ---

    :param file_path:  The path to the file to delete.

    ---

    :returns None:     Deletes the file.
    """
    
    function_name = h.get_function_name()

    try:
        if check_if_file_exists(file_path):
            os.remove(file_path)
    except Exception as e:
        h.print_errror(filename, function_name, e)


def read_meta_data_file(file_path: str, file_type: str) -> pd.DataFrame:
    """
    `read_meta_data_file` will read the meta data file `file_path`.\n

    ---

    :param file_path:  The path to the meta data file.
    :param file_type:  The type of the meta data file.

    ---

    :returns df:  The meta data file.
    """

    function_name = h.get_function_name()

    try:
        df = pd.read_csv(
                         file_path,
                         sep=' ',
                         header = None,
                         names = [
                                  f"start_index_{file_type}",
                                  f"end_index_{file_type}",
                                  f"content_{file_type}"
                                ]
                        )

        return df
    except Exception as e:
        h.print_errror(filename, function_name, e)

def get_meta_file_name(file_path: str) -> tuple[str, str]:
    """
    `get_file_name` will get the file name from the file path `file_path`.\n

    ---

    :param file_path:   The path to the file.

    ---

    :returns sentence:  The file name.
    :returns dialect:   The dialect.
    """

    function_name = h.get_function_name()

    try:
        dialect_and_sentece_array = file_path.split(os.sep)
        dialect = dialect_and_sentece_array[-3]
        sentence = dialect_and_sentece_array[-1].split(".")[0]

        return sentence, dialect
    except Exception as e:
        h.print_errror(filename, function_name, e)

def make_meta_data_frame(file_type: str, for_file: str = "") -> pd.DataFrame:
    """
    `make_meta_data_frame` will make a meta data frame from the meta data file `file_path`.\n

    ---

    :param file_type:  The type of the meta data file.
    :param for_file:   `for_file = ""`\tThe file to make the meta data frame for.


    ---

    :returns type_df:  The meta data frame.
    """

    function_name = h.get_function_name()

    try:
        dfs = []

        if for_file == "":
            only_one_type = put_in_list(file_type, data_dic)                             # Put all files of type `file_type` in a list

            for file_path in only_one_type:                                              # Loop over all files of the type.
                df = read_meta_data_file(file_path, file_type)
        else:
            df = read_meta_data_file(for_file, file_type)
            
        dfs.append(df)
        
        
        type_df = pd.concat(dfs, ignore_index = True)

        return type_df
    except Exception as e:
        h.print_errror(filename, function_name, e)

def make_meta_data_frames (file_types: list[str], data_dic: dict, for_file: str = "") -> dict[str, pd.DataFrame]:
    """
    `make_meta_data_frames` will make a meta data frame from the meta data file `file_path`.\n

    ---

    :param file_types:          The types of the meta data files.
    :param data_dic:            The data dictionary.
    :param for_file:            `for_file = ""`\tThe file to make the meta data frame for.

    ---

    :returns meta_data_frames:  The meta data frames.
    """

    function_name = h.get_function_name()

    try:
        first_type = file_types[0]

        hash_dict = {}
        meta_data_frames = {}

        all_files = put_in_list(first_type, data_dic)

        for file_type in file_types:
            df_for_type = make_meta_data_frame(file_type, hash_dict, for_file)

            meta_data_frames[file_type] = df_for_type

        return meta_data_frames
    except Exception as e:
        h.print_errror(filename, function_name, e)
# >>>>>>>>>> END WORKING WITH FILES <<<<<<<<<<

# >>>>>>>>>> GET PATH INFORMATION <<<<<<<<<<
def get_base_file_name(file_path: str) -> str:
    """
    `get_base_file_name` will get the base file name from the file path `file_path`.\n

    ---

    :param file_path:         The path to the file.

    ---

    :returns base_file_name:  The base file name.
    """

    function_name = h.get_function_name()

    try:
        base_file_name = os.path.basename(file_path)
        base_file_name = base_file_name.split(".")[0]

        return base_file_name
    except Exception as e:
        h.print_errror(filename, function_name, e)

def get_file_extension(file_path: str) -> str:
    """
    `get_file_extension` will get the file extension from the file path `file_path`.\n

    ---

    :param file_path:         The path to the file.

    ---

    :returns file_extension:  The file extension.
    """

    function_name = h.get_function_name()

    try:
        file_extension = os.path.splitext(file_path)[1]

        return file_extension
    except Exception as e:
        h.print_errror(filename, function_name, e)

def get_path(file_path: str) -> str:
    """
    `get_path` will return the path of the given file

    ---

    :param file_path:  The path  of the do analyse file.

    ---

    :return output:    The path of the file.
    """

    function_name = h.get_function_name()

    try:
        output = os.path.dirname(file_path)

        return output
    except Exception as e:
        h.print_errror(filename, function_name, e)


def get_output_path(file_path: str) -> str:
    """
    `get_output_path` will get the output path from the file path `file_path`.
    This means that it will keep the directory structure intact, but change it to the output directory.

    ---

    :param file_path: The path to the file.

    ---

    :returns output:  The output path.
    """
    
    output = file_path

    path_no_extension = file_path.split(".")[0]                                          # Get path without extension
    splitted_path_no_extension = path_no_extension.split(os.sep)                         # Split into array to get pat structure.
    file_name = get_base_file_name(file_path)                                            # Get the file name
    file_name = file_name.split("-")[0]                                                  # Sanitise file name
    file_name = file_name.split("_")[0]

    path_no_head = f"{os.sep}".join(splitted_path_no_extension[0:-1])                    # Get path to directory in which file resides.
    path_no_head = path_no_head.replace(".C", "C")
  
    if path_no_head == data_path:                                                        # If the file is in the data folder can just use the output path
        out_path = output_path
    else:                                                                                # Otherwise look what the actual path is within the data folder and transplant that to the output direcotry.
        structure_after_data_path = path_no_head.split(data_path)[1]
        structure_after_data_path = structure_after_data_path.split(os.sep)[1:]
        structure_after_data_path = f"{os.sep}".join(structure_after_data_path)

        out_path = h.concat_paths(output_path, structure_after_data_path)


    out_path = out_path.replace(f"{os.sep}TEST", "")                                     # Remove the difference between test and train    
    out_path = out_path.replace(f"{os.sep}TRAIN", "")
    
    create_directory(out_path)                                                         # Create this directory

    output = h.concat_paths(out_path, file_name)                                        # Make final output path

    return output
# >>>>>>>>>> END GET PATH INFORMATION <<<<<<<<<<

# >>>>>>>>>> MAIN <<<<<<<<<<
read_directory(data_path, data_dic)
seperate_on_file_type(data_dic)

def main() -> list[str]:
    """
    `main` will run the main function of this file. 
    This means that it will put the wanted file-extensions in a list and shown.

    ---

    :param None:

    ---

    :returns paths:  The paths to the meta data files.
    """

    function_name = h.get_function_name()

    try:
        file_types = ["WRD", "PHN"]

        data_dic = {}

        data_dic = read_directory(data_path, data_dic)
        data_dic = seperate_on_file_type(data_dic)
        metadata_dic  = make_meta_data_frames(file_types, data_dic)
        paths = []

        for file_type, df in metadata_dic.items():
            filename = f"{file_type}.csv"
            path = h.concat_paths(data_path, filename)

            df.to_csv(path, index = False)

            paths.append(path)

        return paths
    except Exception as e:
        h.print_errror(filename, function_name, e)
# >>>>>>>>>> END MAIN <<<<<<<<<<


if __name__ == "__main__":
    main()


