# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
import os
from tabnanny import check
import numpy as np
import time
import pandas as pd
import inspect
# >>>>>>>>>> END IMPORTS <<<<<<<<<<

# >>>>>>>>>>   CONSTANTS   <<<<<<<<<<
csv_ext = ".csv"
svg_ext = ".svg"
line_range = 50
project = "thesis-praat-poc"
# >>>>>>>>>> END CONSTANTS <<<<<<<<<<

# >>>>>>>>>>   file_information   <<<<<<<<<<
def get_file_name(file_path: str) -> str:
    """
    `get_file_name` will return the pure filename of the given file

    ---

    :param file_path:  The path  of the do analyse file.

    ---

    :return output:    The base of the filepath.
    """

    output = os.path.basename(file_path)

    return output

def get_path(file_path: str) -> str:
    """
    `get_path` will return the path of the given file

    ---

    :param file_path:  The path  of the do analyse file.

    ---

    :return output:    The path of the file.
    """

    output = os.path.dirname(file_path)

    return output


def check_if_exists(path: str) -> bool:
    """
    `check_if_exists` will check if a file exists at the given path.

    ---

    :param path:     The path to the file.

    ---

    :return exists:  True if the file exists, False otherwise.
    """

    try:
        exists = os.path.exists(path)
    
        return exists
    except Exception as e:
        print_errror(filename, get_function_name(), e)


def generateUniqueFilename(basename: str, file_ext: str) -> str:
    """
    `generateUniqueFilename` adds a timestamp to filenames
    
    ---

    :param basename:  The base name of the file.
    :param file_ext:  The extension of the file.

    ---

    :return output:  The unique filename
    """

    try:
        timestamp = time.strftime("%Y%m%d-%H%M%S", time.localtime())
        output = f"{basename}-{timestamp}.{file_ext}"

        return output
    except Exception as e:
        print_errror(filename, get_function_name(), e)
# >>>>>>>>>> END file_information <<<<<<<<<<

filename = get_file_name(__file__)

# >>>>>>>>>>   OUTPUT   <<<<<<<<<<
def make_text_colour(text: str, colour: str) -> str:
    """
    `make_text_colour` returns a string with the given text in the given colour.

    ---

    :param text:      The text to colour.
    :param colour:    The colour to use.

    ---

    :return output:  The coloured text.
    """

    colour_dict = {
                   "red": "\033[91m",
                   "green": "\033[92m",
                   "yellow": "\033[93m",
                   "blue": "\033[94m",
                   "magenta": "\033[95m",
                   "cyan": "\033[96m",
                   "white": "\033[97m",
                   "reset": "\033[0m"
                  }	

    return f"{colour_dict[colour]}{text}{colour_dict["reset"]}"


def print_slow(text: str, delay: float = 0.1) -> None:
    """
    `print_slow` will print the text slowly.

    ---

    :param text:    The text to print.
    :param delay:   The delay between each character.

    ---

    :return None:   It will print the text slowly.
    """

    for char in text:
        print(char, end = "", flush = True)
        time.sleep(delay)

def print_errror(file: str, function: str, error: str) -> None:
    """
    `print_errror` prints the error message and the function that caused it.

    ---

    :param file:      The file that caused the error.
    :param function:  The function that caused the error.
    :param error:     The error message.

    ---

    :return None:     It will print the error message and the function that caused it.
    """

    log_path = concat_paths(".", "Logs")
    createPath(log_path)
    
    lgf = concat_paths(log_path, f"{project}-Error_log.log")
    msg = f"ERROR\t--\t`{file}.{function}`:\n{error}\n"
    logfile = generateUniqueFilename(lgf, "log")

    print(make_text_colour(msg, "red"))
    append_to_file(logfile, msg)

def print_line(delim: str = "=", length:int = 50) -> str:
    """
    `print_line` prints a line of the given length with the given delimiter.\n
    We will use "+" as model-seperator giving it a blue colour.

    ---

    :param delim:   The delimiter to use.
    :param length:  The length of the line.

    ---

    :return lines:  The line of the given length with the given delimiter.
    """

    try:
        lines = ""

        for _ in range(length):
            lines += delim
        
        if delim == "+":
            lines = make_text_colour(lines, "blue")

        return lines
    except Exception as e:
        print_errror(filename, get_function_name(), e)

def pretty_print_dict(d: dict, lvl: int = 0) -> str:
    """
    `pretty_print_dict` will print a dictionary in a nice way.

    ---
    
    :param d:        The dictionary to print
    :param lvl:      `lvl = 0`\tThe level of indentation

    ---

    :return output:  The dictionary stringified in a nice way
    """

    try:
        output = print_lvl("{\n", lvl)
        max_size = max(len(key) for key in d.keys())

        for key, value in d.items():
            output += print_lvl(
                                f"{key:<{max_size + 1}}:\t{print_lvl(value, lvl + 1)}\n",
                                lvl + 1
                               )

        output += print_lvl("}", lvl)

        return output
    except Exception as e:
        print_errror(filename, get_function_name(), e)

def pretty_print_array(a: list, lvl: int = 0) -> str:
    """
    `pretty_print_array` will print an array in a nice way.

    ---

    :param a:        The array to print.
    :param lvl:      `lvl = 0`\tThe level of indentation.

    ---

    :return output:  The array stringified in a nice way.
    """
    try:
        output = print_lvl("[", lvl)

        for  value in a:
            output += print_lvl(f"{print_lvl(value, lvl + 1)},\n", lvl + 1)

        output += print_lvl("]", lvl)

        return output
    
    except Exception as e:
        print_errror(filename, get_function_name(), e)   

def pretty_print(x: object, lvl: int = 0) -> str:
    """
    `pretty_print` will print an x in a nice way.

    ---

    :param x:        The object to print.
    :param lvl:      `lvl =  0`\tThe level of indentation.

    ---

    :return output:  The object stringified in a nice way.
    """

    try:
        if isinstance(x, dict):
            output = pretty_print_dict(x, lvl)
        elif is_array(x):
            output = pretty_print_array(x, lvl)
        else:
            output = print_lvl(f"{x}", lvl, is_tab = False)

        return output

    except Exception as e:
        print_errror(filename, get_function_name(), e)

def print_lvl(msg: str, lvl: int = 0, is_tab: bool = True) -> str:
    """
    `print_lvl` will print a message with the given level of indentation.

    ---

    :param msg:      The message to print.
    :param lvl:      `lvl =  0`\tThe level of indentation.
    :param is_tab:   `is_tab = True`\tWhether to use tabs or spaces.

    ---

    :return output:  The message stringified in a nice way.
    """

    try:
        white_space = "\t" if is_tab else " "

        output = white_space * lvl + msg

        return output
    except Exception as e:
        print_errror(filename, get_function_name(), e)
# >>>>>>>>>> END OUTPUT <<<<<<<<<<

# >>>>>>>>>>   CSV   <<<<<<<<<<
def readCsv(filename: str, skip_header: bool = True) -> np.array:
    """
    `readCsv` reads a csv file into a numpy matrix.
    
    ---

    :param filename:           Path to the csv file.

    ---

    :return np.array(values):  Matrix of the values.
    """
    try:
        if skip_header:
            df = pd.read_csv(filename, skiprows =  0, header = None)
        else:
            df = pd.read_csv(filename)
        
        values = np.array(df.values)

        return np.array(values)
    except Exception as e:
        print_errror(filename, get_function_name(), e)
# >>>>>>>>>> END CSV <<<<<<<<<<

# >>>>>>>>>>   FILE   <<<<<<<<<<
def createPath(path: str) -> None:
    """
    `createPath` creates a directory if it does not exist

    ---

    :param path:   The path to the directory

    ---

    :return None:  It will check if the directory exists if it does not it will create it.
    """
    try:
        os.stat(path)
    except:
        os.mkdir(path)

def createFile(path: str) -> None:
    """
    `createFile` will create a file at the given path with the given content.

    ---

    :param path:   The path to the file.

    ---

    :return None:  It will create a file at the given path with the given content.
    """

    try:
        if not check_if_exists(path):
            f = open(path, "w")
            f.close()
    except Exception as e:
        print_errror(filename, get_function_name(), e)


def append_to_file(path: str, content: str) -> None:
    """
    `append_to_file` will append the given content to the file at the given path.\n
    If the file does not exist it will create it.

    ---

    :param path:     The path to the file.
    :param content:  The content to append.

    ---

    :return None:    It will append the given content to the file at the given path.
    """

    try:
        if check_if_exists(path):
            f = open(path, "a")
        else:
            f = open(path, "w")

        f.write(content)
        f.close()
    except Exception as e:
        print_errror(filename, get_function_name(), e)
    finally:
        f.close()    


def get_function_name() -> str:
    """
   `get_function_name` will give the name of the calling function.

    ---

    :param None:

    ---

    :return output:  The name of the function that calls this function.
    """

    try:
        output =  inspect.currentframe().f_back.f_code.co_name

        return output
    except Exception as e:
        print_errror(filename, get_function_name(), e)

def delete_file(file_path: str) -> None:
    """
    `delete_file` will delete the file `file_path`.

    ---

    :param file_path:  The path to the file to delete.

    ---

    :returns None:     Deletes the file.
    """
    
    try:
        if check_if_exists(file_path):
            os.remove(file_path)
    except Exception as e:
        print_errror(filename, get_function_name(), e)
def concat_paths(path1: str, path2: str) -> str:
    """
    `concat_paths` will concatenate two paths.

    ---

    :param path1:    The first path.
    :param path2:    The second path.

    ---

    :return output:  The concatenated paths.
    """

    try:
        output = os.path.join(path1, path2)

        return output
    except Exception as e:
        print_errror(filename, get_function_name(), e)
# >>>>>>>>>> END FILE <<<<<<<<<<

# >>>>>>>>>>   CHECKS   <<<<<<<<<<
def is_array(x: object) -> bool:
    """
    `is_array` checks if the given object is an array.

    ---

    :param x:        The object to check.

    ---

    :return output:  True if the object is an array, False otherwise.
    """

    output = isinstance(x, np.ndarray) or isinstance(x, list)

    return output

def is_int(x: object) -> bool:
    """
    `is_int` checks if the given object is an integer.

    ---

    :param x:        The object to check.

    ---

    :return output:  True if the object is an integer, False otherwise.
    """

    try:
        output = isinstance(x, int) or isinstance(x, np.int64)

        return output
    except Exception as e:
        print_errror(filename, get_function_name(), e)
# >>>>>>>>>> END CHECKS <<<<<<<<<<

# >>>>>>>>>>   TIME   <<<<<<<<<<
def calculate_duration(start_time: time.time, end_time: time.time) -> tuple:
    """
    `calculate_duration` returns the time difference between `start_time` and `end_time` in hours, minutes, and seconds.

    ---

    :param start_time:      Start time (in seconds or as a datetime object).
    :param end_time:        End time (in seconds or as a datetime object).

    ---

    :return duration_hour:  The duration in hours.
    :return duration_min:   The duration in minutes (excluding full hours).
    :return duration_sec:   The duration in seconds (excluding full minutes).
    """
    
    try:
        duration = end_time - start_time
        
        duration_hour = duration // 3600
        duration_min = (duration % 3600) // 60
        duration_sec = duration % 60

        return int(duration_hour), int(duration_min), int(duration_sec)
    except Exception as e:
        print_errror(filename, get_function_name(), e)


def print_start(part: str, delim: str = "=") -> None:
    """
    `print_start` prints the start of a part of the code.

    ---

    :param part:  Part of the notebook that is being run.
    :param delim: The dilimeter to show the start for normal Start-of-Part is "=". For Start-of-Model is "+"

    ---

    :return None:  It will print the start of a part of the code.
    """

    try:
        lines = print_line(delim, line_range)    

        print_slow(f"{lines}\nSTART OF {part}\n")
    except Exception as e:
        print_errror(filename, get_function_name(), e)

def print_duration(start_time: time.time, end_time: time.time, part: str, delim: str = "=") -> None:
    """
    `print_duration` prints the time difference between `start_time` and `end_time` in hours, minutes, and seconds.

    ---

    :param start_time:  Start time (in seconds or as a datetime object).
    :param end_time:    End time (in seconds or as a datetime object).
    :param part:        Part of the notebook that is being run.
    :param delim:       The dilimeter to show the end for normal End-of-Part is "=". For End-of-Model is "+" 

    ---

    :return None:       It will print the duration in hours, minutes, and seconds.
    """

    try:
        duration_hour, duration_min, duration_sec = calculate_duration(start_time, end_time)

        lines = print_line(delim, line_range)

        print_slow(f"{part} took {duration_hour:02d}:{duration_min:02d}:{duration_sec:02d} to run.\n{lines}\n")
    except Exception as e:
        print_errror(filename, get_function_name(), e)
# >>>>>>>>>> END TIME <<<<<<<<<<<
