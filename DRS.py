# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
from ast import Dict, match_case
from math import inf
import os, sys
from os.path import exists
from tabnanny import verbose
from unittest import result
from matplotlib import pyplot as plt
import pandas as pd
from requests import head
from tqdm import tqdm
import parselmouth as pm
from scipy.stats import pearsonr
import numpy as np

import json

from fpt import drs
## 0. Import the library of functions
sys.path.insert(0, './resonance/')
import execute_fpt as fpt

import Persistence as pers
import helpers as h
# >>>>>>>>>> END IMPORTS <<<<<<<<<<

# >>>>>>>>>>   PREPARING   <<<<<<<<<<
data_path = pers.data_path
output_path = pers.output_path
filename = h.get_file_name(__file__)
size_TIMIT = 6_300
img_ext = "svg"
window_size = 0.5

keep_track_of_empties = False
overwrite_dict = {
                  "FND": True,
                  "COR": True,
                  "FORM": True,
                  "DRS": True
                 }
empty_datasets = []

dialects_dict = {
                 "DR1": "New England",
                 "DR2": "Northern",
                 "DR3": "North Midland",
                 "DR4": "South Midland",
                 "DR5": "Southern",
                 "DR6": "New York City",
                 "DR7": "Western",
                 "DR8": "Army Brat"
                }
files_dict = {
              "SA": "Dialect sentences",
              "SX": "Phonetically-compact (good coverage phoneme pairs)",
              "SI": "Phonetically-diverse sentences"
             }
# >>>>>>>>>> END PREPARING <<<<<<<<<<

# >>>>>>>>>>   FUNCTIONS   <<<<<<<<<<
def get_x_cents_from_frequency(frequency:float, window_size:float = window_size):
    """
    `get_x_cents_from_frequency` will return x cents from the given frequency in Hz.

    # Arguments

    - `frequency:float`:         The frequency in Hz.
    - `window_size:float`:       The window size in cents.

    # Returns

    - `target_frequency:float`:  The frequency in cents.
    """

    cent_fraction = window_size / 1200
    multiple = 2 ** cent_fraction

    target_frequency = frequency * multiple

    return target_frequency
def get_max_power_results(results:pd.DataFrame, reduce:bool = False):
    """
    `get_max_power_results` will get the maximum power results from the dataframe `results`.

    ---

    :param results:           The dataframe of the results.
    :param reduce:            `reduce = False`\tReduce the frequencies to smaller frequency.

    ---

    :returns output_results:  The dataframe of the results.
    """

    output_results = pd.DataFrame()
    praat_times = results["Time_s"].unique()
    default_dictionary = {"power": -inf, "frequency": -inf, "chatter_df": pd.DataFrame()}
    power_dictionary = {time: default_dictionary.copy() for time in praat_times}

    for output in results.iterrows():                                                    # Loop over the results
        praat_t = output[1]["Time_s"]                                                    # Get result information.
        power = output[1]["power_sum"]
        frequency = output[1]["chakra"]

        result_dictionary = power_dictionary.get(praat_t, default_dictionary)            # Check if the power has already been seen.

        power_seen_is_bigger =  result_dictionary["power"] > power

        if power_seen_is_bigger:
            continue
        
        if reduce:                                                                       # If reduce is True, reduce the frequency.
            frequency_factor = frequency / result_dictionary["frequency"] if result_dictionary["frequency"] > 0 else 1
            frequency_int_factor = frequency // result_dictionary["frequency"] if result_dictionary["frequency"] > 0 else 1

            fits = False

            additives = np.arange(-1, 1, 0.5)

            for additive in additives:                                                   # Check the integer before, add and after factor.
                freq_plus_additive = frequency_int_factor + additive
                delta_factor = abs(frequency_factor - freq_plus_additive)

                delta_fits = delta_factor <= window_size                                     # Check if the factor is in the window.

                if delta_fits:                                                               # If so set fits to True & break the loop.
                    fits = True
                    break
                
            if fits:
                used_frequency = frequency if frequency < result_dictionary["frequency"] else result_dictionary["frequency"]

                frequency = used_frequency

        upated_result_dictionary =  {                                                    # Make new dictionary with the power and the dataframe.
                                     "power": power,
                                     "frequency": frequency,
                                     "chatter_df": output[1]
                                    }

        power_dictionary[praat_t] = upated_result_dictionary                             # Update the dictionary       
    for (praat_time, dictionary) in power_dictionary.items():                            # Loop over the dictionary to make the actual dataframe.
        df = dictionary["chatter_df"]
        df = df.to_frame().T

        output_results = pd.concat([output_results, df], ignore_index=True)
    
    output_results = output_results if not output_results.empty else results

    return output_results

def perform_fpt(path_input:str, path_output:str = output_path, run_light:bool = False, verbose:bool = False):
    """
    `perform_fpt` will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS
    
    ---

    :param path_input:    The path to the file.
    :param path_output:   `path_output = output_path`\nThe path to the output folder.
    :param run_light:     `run_light =  True`\nIf True, will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS.
    :param verbose:       `verbose =  False`\nIf True, will print extra info.

    ---
    
    :returns spectogram:  The spectrogram of the signal.
    :returns f0:          The fundamental frequencies of the signal.
    """

    spectogram = []
    signal = []
    f0 = []
    function_name = h.get_function_name()

    try:
        full_file_output_path = pers.get_output_path(path_input)

        full_file_output_base = f"{full_file_output_path}_base"
        full_file_output_extended = f"{full_file_output_path}_extended"

        path_dictionary = {
                           "filename": file_name,
                           "input_path": path_input,
                           "output_path": full_output_path,
                           "path_base": full_file_output_base,
                           "path_extended": full_file_output_extended
                          }
        
        double_work = pers.check_for_double_work(
                                                 f"{full_file_output_base}.csv",
                                                 f"{full_file_output_extended}.csv"
                                                )
        if not double_work:
            if verbose:
                msg = f"The {full_file_output_base}.csv & {full_file_output_extended}.csv files do not exist.\nSkipping this file..."

                print(msg)
            
            spectogram, signal,  f0 = fpt.execute_fpt(
                                                       path_dictionary = path_dictionary,
                                                       accuracy =  fpt.ACCURACY,
                                                       max_freq = fpt.MAX_FREQ,
                                                       run_light = True
                                                     )
        else:
            if run_light:
                pers.delete_file(path_input)
            else:
                if verbose:
                    msg = f"The {full_file_output_base}.csv files already exist.Loading it now ..."
                    print(msg)
                
                spectogram = pd.read_csv(f"{full_file_output_base}.csv") if exists(f"{full_file_output_base}.csv") else None
                f0 = pd.read_csv(f"{full_file_output_extended}.csv")

        if run_light:
            if verbose:
                msg = "Running late so deleting file ..."
                print(msg)
            
            pers.delete_file(path_input)
    except Exception as e:
        h.print_errror(filename, function_name, e)
    return spectogram, signal, f0

def get_pitch_from_praat(path_input:str, path_output:str = output_path,  verbose:bool = False):
    """
    `get_pitch_from_praat` will get the pitch from Praat and save it as a CSV in `./fpt/data/output`
    
    ---

    :param path_input:    The path to the file.
    :param path_output:   `path_output = output_path`\nThe path to the output folder.
    :param verbose:       `verbose =  False`\nIf True, will print extra info.

    ---
    
    :returns pitch_df:    The pitch of the signal.
    """

    function_name = h.get_function_name()

    try:
        pitch_df = None

        base_name = pers.get_base_file_name(path_input)
        no_info = base_name.split("-")[0]
        praat_info = f"{no_info}_FND_-_praat.csv"
        full_output = h.concat_paths(path_output, praat_info)

        if verbose:
            print(f"{path_input} \n\t->\n{full_output}")

        praat_file_exists = pers.check_if_file_exists(full_output)
        
        if verbose:
            print(f"File exists?\t{praat_file_exists}")

        if praat_file_exists:
            pitch_df = pd.read_csv(full_output)
        else:
            pitch = pm.Sound(path_input)
            pitch = pitch.to_pitch()
            pitch_values = pitch.selected_array['frequency']
            pitch_values[pitch_values == 0] = -1
            time_values = pitch.xs()

            pitch_df = pd.DataFrame({"Time_s": time_values, "F0_Hz": pitch_values})

            pitch_df.to_csv(full_output, index = False)
        
        pitch_df["F0_Hz"] = pitch_df["F0_Hz"].replace(0, -1)

        return pitch_df
    except Exception as e:
        h.print_errror(filename, function_name, e)
def get_fundamental_from_drs(path_input:str, path_output:str = output_path, verbose:bool = False):
    """
    `get_fundamental_from_drs` will get the fundamental from the DRS and save it as a CSV in `./fpt/data/output`
    
    ---

    :param path_input:    The path to the file.
    :param path_output:   `path_output = output_path`\nThe path to the output folder.
    :param verbose:       `verbose =  False`\nIf True, will print extra info.

    ---
    
    :returns pitch_df:    The pitch of the signal.
    """

    function_name = h.get_function_name()

    try:
        drs_df = None
        base_name = pers.get_base_file_name(path_input)
        no_info = base_name.split("-")[0]
        drs_info = f"{no_info}_FND_-_DRS.csv"
        full_output = h.concat_paths(path_output, drs_info)

        if verbose:
            print(f"{path_input} \n\t->\n{full_output}")

        drs_file_exists = pers.check_if_file_exists(full_output)
        overwrite = overwrite_dict.get("DRS", False)

        read_drs_file = drs_file_exists and not overwrite
        
        if verbose:
            print(f"File exists?\t{drs_file_exists}")

        if read_drs_file:
            drs_df = pd.read_csv(full_output)
        else:     
            drs_df_full = pd.read_csv(path_input)
            drs_df = drs_df_full[drs_df_full["f0"] == 1]
            drs_df["t"] = drs_df["onsets"] / drs_df["sample_rate"]  
            drs_df =  drs_df[["t", "frequency", "power"]]         

            drs_df.to_csv(full_output, index = False)

        return drs_df
    except Exception as e:
        h.print_errror(filename, function_name, e)
def get_formand_from_praat(path_input:str, path_output:str = output_path, verbose:bool = False):
    """
    `get_formand_from_praat` will get the formants from Praat and save it as a CSV in `./fpt/data/output`.

    ---

    :param path_input:    The path to the file.
    :param path_output:   `path_output = output_path`\nThe path to the output folder.
    :param verbose:       `verbose =  False`\nIf True, will print extra info.

    ---
    
    :returns formand_df:    The formands of the signal.
    """

    function_name = h.get_function_name()

    try:
        formand_df = None

        base_name = pers.get_base_file_name(path_input)
        no_info = base_name.split("-")[0]
        praat_info = f"{no_info}_FORM_-_praat.csv"
        full_output = h.concat_paths(path_output, praat_info)

        if verbose:
            print(f"{path_input} \n\t->\n{full_output}")

        formand_file_exists = pers.check_if_file_exists(full_output)
        
        if verbose:
            print(f"File exists?\t{formand_file_exists}")

        if formand_file_exists:
            formand_df = pd.read_csv(full_output)
        else:
            pitch = pm.Sound(path_input)
            pitch = pitch.to_pitch()
            pitch_values = pitch.selected_array['frequency']
            pitch_values[pitch_values == 0] = -1
            time_values = pitch.xs()

            formand_df = pd.DataFrame({"Time_s": time_values, "F0_Hz": pitch_values})

            formand_df.to_csv(full_output, index = False)
        
        formand_df["F0_Hz"] = formand_df["F0_Hz"].replace(0, -1)

        return formand_df
    except Exception as e:
        h.print_errror(filename, function_name, e)

def convert_to_audio_cold(CSV_file:str, run_light:bool = True, verbose:bool = False) -> str:
    """
    `convert_to_audio_cold` will convert the csv file to an audio file.

    ---

    :param CSV_file:    Path to the CSV file
    :param run_light:   `run_light =  True`\nIf True, will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS.
    :param verbose:     `verbose =  False`\nIf True, will print extra info.

    ---

    :returns WAV-file:  WAV-file
    """

    try:
        function_name = h.get_function_name()

        splitted_input_path = CSV_file.split(os.sep)
        file_name = splitted_input_path[-1]
        file_name_no_extension = file_name.split(".")[0]
        wav_file = f"{file_name_no_extension}.wav"
        path = f"{os.sep}".join(splitted_input_path[:-1])
        wav_path = os.path.join(path, wav_file)

        if verbose:
            print(f"Converting {CSV_file} -> {wav_path}")

        path_dictionary = {
                           "filename": file_name_no_extension,
                           "output_path": wav_path,
                           "input_path": CSV_file
                          }

        fpt.convert_to_audio_cold(
                                  path_dictionary,
                                  run_light = run_light,
                                  verbose = verbose
                                 )
    except Exception as e:
        h.print_errror(filename, function_name, e)

    return wav_file
def convert_to_audio_hot(spectogram, run_light:bool = True, verbose:bool = False) -> str:
    """
    `convert_to_audio_hot` will convert the spectogram to an audio file.

    ---

    :param spectogram:  The spectogram of the signal.
    :param run_light:   `run_light =  True`\nIf True, will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS.
    :param verbose:     `verbose =  False`\nIf True, will print extra info.

    ---

    :returns WAV-file:  WAV-file
    """
    
    try:
        function_name = h.get_function_name()
        fpt.convert_to_audio_hot(spectogram, run_light = run_light, verbose = verbose)
    except Exception as e:
        h.print_errror(filename, function_name, e)

def convert_to_audio(sepctogram, CSV_file:str = "", run_hot:bool = True, run_light:bool = True, verbose:bool = False, ) -> str:
    """
    `convert_to_audio` will convert the csv file to an audio file.

    ---

    :param sepctogram:  The spectogram of the signal.
    :param CSV_file:    `CSV_file = ""`\n`Path to the CSV file.
    :param run_hot:    `runc_hot =  True`\nIf True, will aspect an inmediate spectorgram otherwise it will read the spectogram from a csv file.
    :param run_light:   `run_light =  True`\nIf True, will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS.
    :param verbose:     `verbose =  False`\nIf True, will print extra info.

    ---

    :returns WAV-file:  WAV-file
    """

    try:
        function_name = h.get_function_name()

        if verbose:
            msg = f"Converting {sepctogram} -> {CSV_file}"
            msg += f"\tRuning hot: {run_hot}"
            msg += f"\tRuning light: {run_light}"

            print(msg)

        if run_hot:
            convert_to_audio_hot(sepctogram, run_light = run_light, verbose = verbose)
        else:
            convert_to_audio_cold(CSV_file, run_light = run_light, verbose = verbose)
    except Exception as e:
        h.print_errror(filename, function_name, e)

def get_rms(results_praat, results_chatter, tolerance:float=0.10) -> float:
    """
    `get_rms` will calculate the RMS between two arrays.
    This RMS is calculated when comparisson is usefull.

    ---

    :param results_praat:    The results of the Praat analysis.
    :param results_chatter:  The results of the Chatter analysis.
    :param tolerance:        `tolerance = 0.10`\nThe tolerance of the agreement.

    ---

    :returns rms:            The RMS
    """

    n = len(results_praat)
    if n == 0: return 0                                                                  # If there are no results, return 0

    differences = np.abs(results_praat - results_chatter)                                # Look how big the difference is.
    within_tolerance = differences <= tolerance                                          # Calculate which values are within the tolerance

    filtered_differences = differences[within_tolerance]

    rms = np.sqrt(np.mean(filtered_differences ** 2))                                    # Calculate the RMS

    return rms
def cohen_kappa_score(results_praat, results_chatter, tolerance:float=0.10) -> float:
    """
    `cohen_kappa_score` will calculate the Cohen's kappa score between two arrays.

    ---

    :param results_praat:   The results of the Praat analysis.
    :param results_chatter: The results of the Chatter analysis.
    :param tolerance:       `tolerance = 0.10`\nThe tolerance of the agreement.

    ---

    :returns kappa:         The Cohen's kappa score.
    """

    n = len(results_praat)
    if n == 0: return 0
    
    results_delta = np.abs(results_praat - results_chatter)                              # Look how big the difference is.
    tolerances = tolerance * results_praat                                               # Calculate the tolerance.
    agreements = results_delta <= tolerances
    p_o = np.sum(agreements) / n                                                         # Calculate the percentage of agreements.

    bins = np.linspace(0, np.max([results_praat, results_chatter]), 50)
    praat_binned = np.digitize(results_praat, bins)
    chatter_binned = np.digitize(results_chatter, bins)
    
    unique_bins = np.unique(np.concatenate([praat_binned, chatter_binned]))
    map_dict = {val: i for i, val in enumerate(unique_bins)}
    
    matrix = np.zeros((len(unique_bins), len(unique_bins)))

    for p, c in zip(praat_binned, chatter_binned):
        matrix[map_dict[p], map_dict[c]] += 1
        
    row_sums = np.sum(matrix, axis=1)
    col_sums = np.sum(matrix, axis=0)
    p_e = np.sum(row_sums * col_sums) / (n**2)

    if p_o >= 1: 
        kappa = 1.0
    else:
        kappa = (p_o - p_e) / (1 - p_e) if (1 - p_e) != 0 else 0
    
    return kappa
def give_pearson_coeff(results_chatter, results_praat, verbose:bool = False) -> dict[str, float]:
    """
    `give_pearson_coeff` will calculate the pearson coefficient between two dataframes.

    ---

    :param results_chatter:  The dataframe of the chatter.
    :param results_praat:    The dataframe of the praat.
    :param verbose:          `verbose =  False`\nIf True, will print extra info.

    ---

    :returns pearson_dict:   A dictionary with the pearson coefficient and the p-value.
    """
    
    function_name = h.get_function_name()
    pearson_dict = {"corr_coeff": None, "p_value": None, "kappa": None}
    size_treshold = 2

    try:      
        results_chatter = np.array(results_chatter, dtype=np.float64)
        results_praat = np.array(results_praat, dtype=np.float64)

        size_results_chatter = len(results_chatter)
        size_results_praat = len(results_praat)

        chatter_big_enough = size_results_chatter >= size_treshold
        praat_big_enough = size_results_praat >= size_treshold
        results_big_enough = chatter_big_enough and praat_big_enough
        results_same_enough = size_results_chatter == size_results_praat

        do_coeffs = results_big_enough and results_same_enough

        if verbose:
            msg = f"Calculating pearson coefficient between\n\t{results_chatter}\n\t{results_praat}"
            print(msg)

        if do_coeffs:
            corr_coeff, p_value = pearsonr(results_praat, results_chatter, axis = None)  # Calculate Pearson correlation
            kappa = cohen_kappa_score(results_praat, results_chatter)                    # Calculate Cohen's kappa
            rms = get_rms(results_praat, results_chatter)                                # Calculate the RMS
            
            if verbose:
                print(f"Overall Pearson coefficient:\t{corr_coeff}\nP-value:\t\t{p_value}")
            
            pearson_dict = {
                            "corr_coeff": corr_coeff,
                            "p_value": p_value,
                            "kappa": kappa,
                            "rms": rms
                           }
            
            valid_indices = results_chatter != 0                                         # Avoid division by zero
            factors = np.zeros_like(results_chatter)
            factors[valid_indices] = results_praat[valid_indices] / results_chatter[valid_indices]
            
            target_factors = np.arange(0.1, 1.1, 0.1)
            tolerance = 0.05
            
            for target_factor in target_factors:
                mask = np.abs(factors - target_factor) <= tolerance
                n_samples = np.sum(mask)
                
                if n_samples < size_treshold:
                    continue

                results_chatter_filtered = results_chatter[mask] * target_factor
                results_praat_filtered = results_praat[mask]
                
                corr_coeff_filtered, p_value_filtered = pearsonr(
                                                                    results_praat_filtered, 
                                                                    results_chatter_filtered, 
                                                                    axis = None
                                                                )
                
                if verbose:
                    print(f"\nFiltered for factor ≈ {target_factor:.1f} (n={n_samples}):")
                    print(f"Pearson coefficient:\t{corr_coeff_filtered:.4f}")
                    print(f"P-value:\t\t{p_value_filtered:.4f}")
                
                factor_key = f"factor_{target_factor:.1f}"
                pearson_dict[factor_key] = {
                                            "corr_coeff": corr_coeff_filtered,
                                            "p_value": p_value_filtered
                                            }
    except Exception as e:
        h.print_errror(filename, function_name, e)
    
    return pearson_dict

def plot_pearson_coeffs(title:str, base_path:str, xs, ys,  x_label:str, y_label:str, max_x:float, max_y:float, show_plots:bool = False, save_plots:bool = False, img_ext:str = img_ext, legend:bool = True, lgd = []) -> None:
    """
    `plot_pearson_coeffs` will plot the pearson coefficient between two dataframes.

    ---

    :param title:       The title of the plot.
    :param base_path:   The base path of the plot.
    :param xs:          The x-axis of the plot.
    :param ys:          The y-axis of the plot.
    :param x_label:     The label of the x-axis.
    :param y_label:     The label of the y-axis.
    :param max_x:       The maximum value of the x-axis.
    :param max_y:       The maximum value of the y-axis.
    :param show_plots:  `show_plots = True`\nIf True, will show the plot.
    :param save_plots:  `save_plots = False`\nIf True, will save the plot.
    :param img_ext:     The extension of the image.
    :param legend:      `legend = True`\nIf True, will show the legend.
    :param lgd:         The legend.

    ---

    :returns None:      Plots the pearson coefficient.
    """

    function_name = h.get_function_name()

    try:
        markers = ['o', 's', '^', '*', 'x']
        colours = ['blue', 'green', 'red', 'cyan', 'magenta']

        for i in range(len(xs)):
            marker = markers[i]
            colour = colours[i]

            plt.plot(xs[i], ys[i], marker = marker, color = colour, linestyle = 'None') 

        plt.title(title)
        plt.xlabel(x_label)
        plt.ylabel(y_label)

        plt.xlim(0, max_x + 1)
        plt.ylim(0, max_y + 1)
        plt.legend(lgd) if legend and (len(lgd) > 0) else None

        file_name = f"{base_path} - {title}.{img_ext}"
        file_name = file_name.replace(" ", "_")

        plt.savefig(file_name) if save_plots else None
        plt.show() if show_plots else None
    except Exception as e:
        h.print_errror(filename, function_name, e)
    finally:
        plt.close()

def give_directory_all(file_name:str, verbose:bool = False) -> str:
    """
    `give_directory_all` will give the directory of a WAV-file.
    This is in the case all WAV-files are looked at.

    ---

    :param file_name:    The path to the WAV-file.
    :param verbose:      `verbose =  False`\nIf True, will print extra info.

    ---

    :returns directory:  The directory of the WAV-file.
    """

    function_name = h.get_function_name()
    
    try:
        directory = "All"

        return directory
    except Exception as e:
        h.print_errror(filename, function_name, e)
def give_directory_dialects(file_name:str, verbose:bool = False) -> str:
    """
    `give_directory_dialects` will give the directory of a WAV-file.
    This is in the case WAV-files are looked at per dialect.

    ---

    :param file_name:    A dictionary with the pearson coefficients for each WAV-file.
    :param verbose:      `verbose =  False`\nIf True, will print extra info.

    ---

    :returns directory:  A dictionary with the pearson coefficients for each WAV-file.
    """
    
    function_name = h.get_function_name()

    try:
        file_name_post_data = file_name.split(data_path)[1]
        directory = file_name_post_data.split(os.sep)[2]

        return directory
    except Exception as e:
        h.print_errror(filename, function_name, e)
def give_directory_gender(file_name:str, verbose:bool = False) -> str:
    """
    `give_directory_gender` will give the directory of a WAV-file.
    This is in the case WAV-files are looked at per gender.

    ---

    :param file_name:    A dictionary with the pearson coefficients for each WAV-file.
    :param verbose:      `verbose =  False`\nIf True, will print extra info.

    ---

    :returns directory:  A dictionary with the pearson coefficients for each WAV-file.
    """

    function_name = h.get_function_name()

    try:
        directory = give_directory_speakers(file_name, verbose = verbose)
        directory = directory[0]

        return directory
    except Exception as e:
        h.print_errror(filename, function_name, e)
def give_directory_speakers(file_name:str, verbose:bool = False) -> None:
    """
    `give_directory_speakers` will give the directory of a WAV-file.
    This is in the case WAV-files are looked at per speaker.

    ---

    :param file_name:    A dictionary with the pearson coefficients for each WAV-file.
    :param verbose:      `verbose =  False`\nIf True, will print extra info.

    ---

    :returns directory:  A dictionary with the pearson coefficients for each WAV-file.
    """
    
    function_name = h.get_function_name()

    try:
        file_name_post_data = file_name.split(data_path)[1]
        directory = file_name_post_data.split(os.sep)[3]

        return directory
    except Exception as e:
        h.print_errror(filename, function_name, e)
def give_directory_file_type(file_name:str, verbose:bool = False) -> None:
    """
    `give_directory_file_type` will give the directory of a WAV-file.
    This is in the case WAV-files are looked at per file type.

    ---

    :param file_name:    A dictionary with the pearson coefficients for each WAV-file.
    :param verbose:      `verbose =  False`\nIf True, will print extra info.

    ---

    :returns directory:  A dictionary with the pearson coefficients for each WAV-file.
    """

    function_name = h.get_function_name()

    try:
        directory = give_directory_files(file_name, verbose = verbose)
        directory = directory[0:2]

        return directory
    except Exception as e:
        h.print_errror(filename, function_name, e)
def give_directory_files(file_name:str, verbose:bool = False) -> None:
    """
    """

    function_name = h.get_function_name()

    try:
        file_name_post_data = file_name.split(data_path)[1]
        directory = file_name_post_data.split(os.sep)[4]
        directory = directory.split("_")[0]

        return directory
    except Exception as e:
        h.print_errror(filename, function_name, e)

def analyse_results(results, file_type:str, type_analysis:int = 0, verbose:bool = False) -> None:
    """"
    `analyse_results` will calculate the average pearson coefficient and the average p-value.
    To see the pearson coefficient of all files, use `give_pearson_coeffs`.

    ---

    :param results:       A dictionary with the actual fundamentals.
    :param file_type:     `file_type = "all"\nfile_type = "dialect"\nfile_type = "gender"\nfile_type = "speaker"`
    :param type_analysis: `type_analysis = 0`\nTells on what analysis needs to be done.
                            0.  Take averages over all files.
                            1.  Take averages over dialects.
                            2.  Take averages over Genders.
                            3.  Take averages over speakers.
    :param verbose:       `verbose =  False`\nIf True, will print extra info.

    ---

    :returns None:        Prints the average pearson coefficient and the average p-value.
    """
    
    function_name = h.get_function_name()

    try:  
        output_dict = {}
        base_coeffs_file_path = f"pearson_coeffs-{file_type}-{type_analysis}"
        base_coeffs_dir = h.concat_paths(output_path, "Pearson_Coeffs")
        msg = "+++ START +++\n"
        msg_end = "\n+++ END +++"

        pers.create_directory(base_coeffs_dir)

        full_base_coeffs_file_path = h.concat_paths(
                                                    base_coeffs_dir,
                                                    base_coeffs_file_path
                                                   )

        for result_path in tqdm(results, desc = "Processing files", colour="yellow"):
            if verbose:
                print(f"Processing:\n\t{result_path}")

            result_df = pd.read_csv(result_path)

            size_results = result_df.shape[0]
            there_are_results = size_results > 0
            do_drs = "freq-DRS" in result_df.columns

            if (not there_are_results):
                continue
            
            match type_analysis:
                case 0:
                    directory = give_directory_all(result_path, verbose)
                case 1:
                    directory = give_directory_dialects(result_path, verbose)
                case 2:
                    directory = give_directory_gender(result_path, verbose)
                case 3:
                    directory = give_directory_speakers(result_path, verbose)
                case 4:
                    directory = give_directory_file_type(result_path, verbose)
                case 5:
                    directory = give_directory_files(result_path, verbose)
                case _:
                    raise Exception(f"Unknown type_analysis: {type_analysis}")
                
            if verbose:
                print(f"\tThe directory is:\t{directory}")

            data_dict = {
                         "praat": result_df["praat"].values,
                         "chatter": result_df["chakra"].values,
                        }

            if do_drs:
                data_dict["drs"] = result_df["freq-DRS"].values

            output_dict[directory] = output_dict.get(directory, []) + [data_dict]

        for (directory, information) in output_dict.items():
            full_coeffs_file_path = f"{full_base_coeffs_file_path}-{directory}.csv"

            file_exists = pers.check_if_file_exists(full_coeffs_file_path)
            dont_overwrite = (overwrite_dict[file_type] == False) and (overwrite_dict["COR"] == False)
            read_file = file_exists and dont_overwrite

            match type_analysis:
                case 1:
                    translation_directory = dialects_dict[directory]
                    directory = f"{directory}\t=>\t{translation_directory}"
                case (4 | 5):
                    lbl = directory[0:2]

                    translation_directory = files_dict[lbl]
                    directory = f"{directory}\t=>  {translation_directory}"
                case _:
                    pass

            if read_file:
                coeffs_df = pd.read_csv(full_coeffs_file_path)

                cor_coeff = coeffs_df["corr_coeff"].values
                p_value = coeffs_df["p_value"].values
            else:
                chatter_results = np.concatenate([result["chatter"] for result in information])
                praat_results = np.concatenate([result["praat"] for result in information])

                coefficients_results = give_pearson_coeff(
                                                          chatter_results,
                                                          praat_results,
                                                          verbose = verbose
                                                         )
                if do_drs:
                    drs_results = np.concatenate([result["drs"] for result in information])               


                    p_drs_coefficients_results = give_pearson_coeff(
                                                                    drs_results,
                                                                    praat_results,
                                                                    verbose = verbose
                                                                   )
                    c_drs_coefficients_results = give_pearson_coeff(
                                                                    chatter_results,
                                                                    drs_results,
                                                                    verbose = verbose
                                                                   )
                    
                    c_cor_coeff = c_drs_coefficients_results.get("corr_coeff", np.nan)
                    c_p_value = c_drs_coefficients_results.get("p_value", np.nan)
                    p_cor_coeff = p_drs_coefficients_results.get("corr_coeff", np.nan)
                    p_p_value = p_drs_coefficients_results.get("p_value", np.nan)              

                cor_coeff = coefficients_results.get("corr_coeff", np.nan)
                p_value = coefficients_results.get("p_value", np.nan)
                kappa = coefficients_results.get("kappa", np.nan)
                rms = coefficients_results.get("rms", np.nan)

                
                coeffs_df = pd.DataFrame(
                                         {key: [value] for key, value in coefficients_results.items()}
                                        )
                
                
                coeffs_df.to_csv(full_coeffs_file_path, index = False)
        
            dir_msg = f"\t>\tDirectory:\t\t{directory}\n"
            coeffs_msg = f"\t\tPearson Coeff:\n\t\t\tChatter-Praat:\t{cor_coeff}\n\t\t\tκ coeff:\t{kappa}\n\t\t\tRMS:\t{rms}"
            p_msg = f"\t\tP-value:\n\t\t\tChatter-Praat:\t{p_value}\n"

            msg += f"{dir_msg}{coeffs_msg}{p_msg}"
        msg += msg_end
        print(msg)
    except Exception as e:
        h.print_errror(filename, function_name, e)

def align_results(index: int, acceptable_error: float, praat_df: pd.DataFrame, chatter_df: pd.DataFrame, drs_df: pd.DataFrame, results_df: pd.DataFrame):
    """
    `align_results` will align the praat and chatter dataframes.\n

    ---

    :param index:             The index of the current file.
    :param acceptable_error:  The acceptable error.
    :param praat_df:          The praat dataframe.
    :param chatter_df:        The chatter dataframe.
    :param drs_df:            The DRS dataframe.
    :param results_df:        The results dataframe.

    ---

    :returns:                 A boolean if we need to stop early or the dataframe with aligned data.
    """

    function_name = h.get_function_name()

    try:
        df = pd.DataFrame()

        there_are_chatter_values = chatter_df.shape[0] > 0
        there_are_praat_values = praat_df.shape[0] > 0
        there_are_drs_values = drs_df.shape[0] > 0 

        to_cont = there_are_chatter_values and there_are_praat_values                    # It is possible to have no DRS-values as in the case of formands.
        
        if not to_cont:                                                                  # First gate to short circuit.
            return False
        
        chatter_row = chatter_df.iloc[index]
                            
        chatter_time_not_yet_seen = (chatter_row["onset"] not in results_df["t"].values) if index > 0 else True
        have_real_values = chatter_row["frequency"] > -1

        if (not chatter_time_not_yet_seen) or (not have_real_values):                    # If we have seen this time already or there are no real values short circuit to next file.
            return False
    
        chatter_t_i = chatter_row["onset"]                                               # Get chatter information.
        chatter_freq_i = chatter_row["frequency"]
        chatter_power_sum_i = chatter_row["power_sum"]

        praat_df_i = praat_df.copy()
        correct_resonance_dict = {"t": inf, "freq": inf}

        for (_, (t, freq)) in praat_df_i.iterrows():                                     # Run over the praat-DF in order to align with the chatter-DF.                     
            praat_time_difference_current = abs(chatter_t_i - t)                         # Trying to minimize the time difference between the two.
            praat_time_diffent_prev = abs(chatter_t_i - correct_resonance_dict["t"])
            praat_time_not_yet_seen = t not in results_df["Time_s"].values

            smaller_time_difference = praat_time_difference_current <= praat_time_diffent_prev
            time_difference_error = praat_time_difference_current <= acceptable_error
            time_difference_is_smaller = smaller_time_difference and praat_time_not_yet_seen and time_difference_error

            if (not time_difference_is_smaller) or (freq == -1):
                continue

            correct_resonance_dict["t"] = t
            correct_resonance_dict["freq"] = freq
        if there_are_drs_values:
            for (_, (t, freq)) in drs_df.iterrows():
                drs_time_difference_current = abs(chatter_t_i - t)
                drs_time_diffent_prev = abs(chatter_t_i - correct_resonance_dict["t-DRS"])
                drs_time_not_yet_seen = t not in results_df["Time_s"].values

                smaller_time_difference = drs_time_difference_current <= drs_time_diffent_prev
                time_difference_error = drs_time_difference_current <= acceptable_error
                time_difference_is_smaller = smaller_time_difference and drs_time_not_yet_seen and time_difference_error

                if (not time_difference_is_smaller) or (freq == -1):
                    continue

                correct_resonance_dict["t-DRS"] = t
                correct_resonance_dict["freq-DRS"] = freq


        time_is_infinite = correct_resonance_dict["t"] == inf                            # If the time is infinite short circuit to next line.
        freq_is_infinite = correct_resonance_dict["freq"] == inf
        normal_no_go = time_is_infinite or freq_is_infinite

        if there_are_drs_values:
            freq_is_infinite_DRS = correct_resonance_dict["freq-DRS"] == inf
            time_is_infinite_DRS = correct_resonance_dict["t-DRS"] == inf
            drs_no_go = time_is_infinite_DRS or freq_is_infinite_DRS
        else:
            drs_no_go = False

        resonance_dict_faulty = normal_no_go or drs_no_go

        if (resonance_dict_faulty):
            return False
        
        df_dictionary = {
                         "Time_s": [correct_resonance_dict["t"]],
                         "praat": [correct_resonance_dict["freq"]],
                         "t": [chatter_t_i],
                         "chakra": [chatter_freq_i],
                         "power_sum": [chatter_power_sum_i]
                        }
        
        if there_are_drs_values:                                                         # If there are DRS-values add them aswell.
            df_dictionary["t-DRS"] = [correct_resonance_dict["t-DRS"]]
            df_dictionary["freq-DRS"] = [correct_resonance_dict["freq-DRS"]]

        df = pd.DataFrame(df_dictionary)
        df = df.dropna(axis = 1, how = "all")                                            # Drop columns with all NaN values.                       
                                
        size_of_df = len(df)

        output = False if size_of_df == 0 else df

        return output
    except Exception as e:
        h.print_errror(filename, function_name, e)

def plot_better_resonance(input_path: str, save_plots:bool = False, show_plots:bool = False) -> None:
    """
    `plot_better_resonance` will plot the resonances in a better way.

    ---

    :param input_path:  The path to the csv-file with the DRS-values.
    :param save_plots:  `save_plots = False`\tSave the plots.
    :param show_plots:  `show_plots = False`\tShow the plots.

    ---

    :returns None:            Plots the resonances.
    """

    function_name = h.get_function_name()

    try:
        slice_size = 15625 * 10**-6

        base_name = h.get_file_name(input_path)                                          # Get the base name - without the path.
        base_name = base_name.split("_")[0]
        base_path = h.get_path(input_path)                                               # Get the output path.
        bn = base_name.split(os.sep)[-1]                                                 # Remove the extension.

        title = f"Resonances - {bn}"
        plot_path = f"{bn}_-_Resonances.{img_ext}"
        plot_path = f"{base_path}{os.sep}{plot_path}"

        drs_df = pd.read_csv(input_path)

        drs_positive_df = drs_df[drs_df["frequency"] > 0]                                # Only keep positive resonances.

        maximum_time = drs_positive_df["t"].max()

        full_amount_of_slices = maximum_time // slice_size
        amount_of_slices = full_amount_of_slices // 1

        slice_size = amount_of_slices * slice_size

        drs_slice_one = drs_positive_df[drs_positive_df["t"] <= slice_size]
        
        min_freq = drs_slice_one["frequency"].min() - 1                                  # Ad 1 Hz for better visability.
        max_freq = drs_slice_one["frequency"].max() + 10
        
        drs_not_too_much = drs_slice_one[drs_slice_one["frequency"] <= max_freq]

        fpt.plot_resonances(                                                             # Plot the resonances.
                            drs = drs_not_too_much,
                            marker = "power",
                            title = title,
                            output_path = plot_path,
                            scale = 10**3,
                            min_freq = min_freq,
                            max_freq = max_freq,
                            save = save_plots,
                            show = show_plots
                            )
    except Exception as e:
        h.print_errror(filename, function_name, e)
#>>>>>>>>>> END FUNCTIONS <<<<<<<<<<
       

# >>>>>>>>>>    MAIN    <<<<<<<<<<
def prepare_file_list(type_of_file: str, do_full_dataset_check: bool = False) -> tuple[list[str], int]:
    """
    `prepare_file_list` will prepare the file list for the given type of file.

    ---

    :param type_of_file:           The type of file to prepare the file list for.
    :param do_full_dataset_check:  `do_full_dataset_check = False`\nIf True, will check if the script is running on the entire dataset.

    ---

    :returns file_list:            A list of the files of the given type.
    :returns amount_of_files:      The amount of files of the given type.
    """

    file_list = []
    amount_of_files = -1

    try:
        function_name = h.get_function_name()
        data_dict = pers.read_directory(pers.data_path)
        file_list = pers.put_in_list(type_of_file, data_dict)
        amount_of_files = len(file_list)


        if do_full_dataset_check:
            percentage_of_total = (amount_of_files / size_TIMIT) * 100
            
            if percentage_of_total < 50:
                msg = f"You are running the script on less than half of the dataset.\n"
                msg += f"Currently you have {percentage_of_total:.2f}% of the complete dataset"
                colour = "red"
            elif percentage_of_total < 100:
                msg = f"You are running the script on less than the entire dataset.\n"
                msg += f"Currently you have {percentage_of_total:.2f}% of the complete dataset"
                colour = "yellow"
            else:
                msg = f"You are running the script on the entire dataset."
                colour = "green"

            print(f"{h.make_text_colour(msg, colour)}")

    except Exception as e:
        h.print_errror(filename, function_name, e)
    return file_list, amount_of_files

def make_meta_file_CSV(file_path:str,  verbose: bool = False) -> dict[str, str]:
    """
    `make_meta_file_CSV` will make a CSV files for the meta_files for the given file path `file_path`.

    ---
    
    :param file_path:  The path to the file for wich to make the CSV file.
    :param verbose:    `verbose = False`\tIf True, will print information about the file.
    """
    
    function_name = h.get_function_name()

    try:

        file_types = ["WRD", "PHN"]
        out_path = pers.get_output_path(file_path)

        if verbose:
            print(f"Currently processing file\n\t{file_path}\n\t{out_path}")


        output_dict = {}
        
        for file_type in file_types:
            file_type_out = f"{out_path}_{file_type}.csv"

            if verbose:
                print(f"The {file_type} output file is\n\t{file_type_out}")

            if (not pers.check_if_file_exists(file_type_out)):
                base_name = file_path.split(".")[0]

                if verbose:
                    print(f"The basename is\n\t{base_name}")

                file_type_file = f"{base_name}.{file_type}"

                if verbose:
                    print(f"The {file_type} file is\n\t{file_type_file}")
                
                file_type_df = pers.make_meta_data_frame(file_type, file_type_file)
                output_dict[file_type] = file_type_df
                
                file_type_df.to_csv(file_type_out)
            else:
                file_type_df = pd.read_csv(file_type_out)

    except Exception as e:
        h.print_errror(filename, function_name, e)

    return output_dict 


def main_DRS(run_hot:bool = False, run_light:bool = False, verbose:bool = False):
    """
    `main` will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS

    ---

    :param run_hot:    `run_hot =  False`\nIf True, will aspect an inmediate spectorgram otherwise it will read the spectogram from a csv file.
    :param run_light:  `run_light =  False`\nIf True, will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS
    :param verbose:    `verbose =  False`\nIf True, will print extra info.
    
    ---

    :returns None:
    """

    spectograms = []

    try:
        function_name = h.get_function_name()

        WAV_file_list, amount_of_files = prepare_file_list("WAV")                        # Getting different types of files
        
        for i in tqdm(range(amount_of_files), desc = "Processing files"):
            wav_file = WAV_file_list[i]                                                  # Get corresponding files
            
            wav_file_array = wav_file.split(".")                                         # TODO: TOCHK: if this could be seperate function as is done quite often.
            wav_extension = wav_file_array[-1].lower()
            wav_file_name = wav_file_array[0]
            wav_file = f"{wav_file_name}.{wav_extension}"
            wave_only_file = wav_file_name.split(os.sep)[-1]

            if verbose:
                print(f"Processing\n\t{wav_file}.")
            
            spectogram, signal, f0 = perform_fpt(
                                                 wav_file,
                                                 output_path,
                                                 run_light = run_light,
                                                 verbose = verbose
                                                )
            meta_df_dict = make_meta_file_CSV(wav_file, verbose = verbose)
            
            phoneme_df = meta_df_dict["PHN"]
            word_df = meta_df_dict["WRD"]

            if verbose:
                print(f"{f0}\n{phoneme_df}\n{word_df}")
            
            information_dictionary = {
                                      "spectogram": spectogram,
                                      "signal": signal,
                                      "f0": f0,
                                      "phoneme_df": phoneme_df,
                                      "word_df": word_df
                                     }

            spectograms.append(information_dictionary)
            
            if run_light:
                convert_to_audio(spectogram, run_hot = run_hot, verbose = verbose)
    except Exception as e:
        h.print_errror(filename, function_name, e)
    
    return spectograms

def main_meta(verbose:bool = False):
    try:
        function_name = h.get_function_name()

        WAV_file_list, amount_of_files = prepare_file_list("WAV")                        # Getting WAV files
        
        for i in tqdm(range(amount_of_files), desc = "Processing files"):
            wav_file = WAV_file_list[i]                                                  # Get corresponding files
            
            if verbose:
                print(f"Processing\n\t{wav_file}.")
            
            make_meta_file_CSV(wav_file, verbose = verbose)
    except Exception as e:
        h.print_errror(filename, function_name, e)

def main_audio(verobse:bool = False) -> None:
    """
    `main_audio` will run the Fast Padé transform (FPT), extract the fundamental and saves both files as a CSV in `./fpt/data/output` together with the DRS

    ---

    :param verbose:  `verbose =  False`\nIf True, will print extra info.
    
    ---

    :returns None:   The DRS files will be transported to WAV-files
    """

    try:
        function_name = h.get_function_name()

        DRS_file_list, amount_of_files = prepare_file_list("CSV")

        for i in tqdm(range(amount_of_files), desc = "Processing files"):
            DRS_file = DRS_file_list[i]
            percentage = ((i + 1) / amount_of_files) * 100

            if verbose:
                print(f"Currently processing file {DRS_file}\t({percentage:.2f}%)")
            
            convert_to_audio(DRS_file, output_path, verbose = verobse)

            if verbose:
                print(f"We are done with {DRS_file}")
    except Exception as e:
        h.print_errror(filename, function_name, e)

def main_results(type_files:str = "FND",do_coeffs:bool = True,  verbose:bool = False, show_plots:bool = False, save_plots:bool = False, indexes_used = []) -> dict[str, dict[str, float]]:
    """
    `main_results` will calculate the pearson coefficients for different WAV-files.

    ---

    :param type_files:  `type_files =  "FND"`\nIndicator for which type of files will be used.
    :param do_coeffs:   `do_coeffs =  True`\nIf True, will calculate the pearson coefficients.
    :param verbose:     `verbose =  False`\nIf True, will print extra info.
    :param show_plots:  `show_plots =  False`\nIf True, will show the plots.
    :param save_plots:  `save_plots =  False`\nIf True, will save the plots.
    
    ---

    :returns results:   The pearson coefficients
    """

    function_name = h.get_function_name()
    lists_of_results_values = []

    try:
        acceptable_error = 0.02
        min_number_of_results = 3
        do_drs = False
        is_FND = type_files == "FND"
        is_FORM = type_files == "FORM"
        is_HARM = type_files == "HARM"
        do_coeffs = do_coeffs and not is_HARM

        do_random = len(indexes_used) > 0

        if do_random and verbose:
            print(f"The indexes used are\n\t{indexes_used}")

        wav_files, _ = prepare_file_list("WAV", do_full_dataset_check = True)            # Get all WAV-files.

        wav_files.sort()

        wav_files = np.array([file for file in wav_files if (".WAV.wav" in file)])    
        
        if verbose:
            print(f"The {type_files} files are")
        
        results = []
        factors = []
        
        range_todo = indexes_used if do_random else range(len(wav_files))

        for i in tqdm(range_todo, desc = "Processing files", colour = "red"):                            # Loop through praat files & process.
            wav_file = wav_files[i] if isinstance(i, int) else i
            
            if verbose:
                print(f"Processing\n\t{wav_file}.")

            base_name = pers.get_output_path(wav_file)
            extended_file = f"{base_name}_extended.csv"
            chatter_file = f"{base_name}_-_CHATTER_-_{type_files}.csv"
            base_name_no_ext = base_name.split(".")[0]

            out_path = pers.get_output_path(wav_file)
            base_path = out_path
            results_path = f"{base_path}_-_{type_files}.csv"

            wav_file_exists = h.check_if_exists(wav_file)
            result_path_exists = h.check_if_exists(results_path)
            read_result_path = result_path_exists and overwrite_dict.get(type_files, True) == False
            
            if (not wav_file_exists):
                continue
            
            if read_result_path:                                                         # If we can simply read the result do that.
                results.append(results_path)
            else:                                                                        # Else actually compute the result.
                m_out_path = out_path.split(os.sep)[0:-1]                                # Get the path to the folder in which the file resides.
                m_out_path = f"{os.sep}".join(m_out_path)

                if is_FND:                                                               # If we are dealing with FND files.
                    praat_df = get_pitch_from_praat(                                     # Get the pitch from Praat.
                                                    wav_file,
                                                    m_out_path,
                                                    verbose = verbose
                                                   )
                    if do_drs:                                                           # If we want the DRS-information.
                        drs_df = get_fundamental_from_drs(                               # Get the fundamental from DRS.
                                                          extended_file,
                                                          m_out_path,
                                                          verbose = verbose  
                                                         )
                    else:                                                                # Else create an empty dataframe.
                        drs_df = pd.DataFrame()
                else:                                                                    # If we are dealing with FORM files.
                    praat_df = get_formand_from_praat(                                   # Get the formants from Praat.
                                                      wav_file,
                                                      m_out_path,
                                                      verbose = verbose
                                                     )
                    drs_df = pd.DataFrame()
                
                chatter_file_exists = h.check_if_exists(chatter_file)
                
                if verbose:
                    print(f"\tChatter file exists?\t{chatter_file_exists}\n\t\t{chatter_file}")
                if (not chatter_file_exists):
                    continue
                
                chatter_df = pd.read_csv(chatter_file)
                                
                results_df = pd.DataFrame(
                                          columns = [
                                                     "Time_s",
                                                     "praat",
                                                     "t",
                                                     "chakra"
                                                    ]
                                         )
                result_dfs = []
                chatter_df.columns = chatter_df.columns.str.strip()                      # Remove any trailing whitespace.
                results_df.columns = results_df.columns.str.strip()

                chatter_df_size = len(chatter_df)
                chatter_has_values = chatter_df_size > 0

                if not chatter_has_values:                                               # If we don't have any values short circuit to next file.
                    continue
                
                max_frequency = chatter_df["max_freq"].values[0]
                max_time_chatter = max(chatter_df["onset"].values)
                max_time_praat = max(praat_df["Time_s"].values)
                max_time = max(max_time_chatter, max_time_praat)

                df_first = align_results(
                                         0,
                                         acceptable_error,
                                         praat_df,
                                         chatter_df,
                                         drs_df,
                                         results_df
                                        )
                if df_first is not False:                    
                    result_dfs.append(df_first)

                for j in range(1, chatter_df_size):                                      # Run over the over the chatter-DF in order to align with the praat-DF.
                    alignment_result = align_results(
                                                     j,
                                                     acceptable_error,
                                                     praat_df,
                                                     chatter_df,
                                                     drs_df,
                                                     results_df
                                                    )
                    if alignment_result is False:
                        continue
                    
                    result_dfs.append(alignment_result)
                
                if len(result_dfs) == 0:
                    continue
            
                results_df = pd.concat(result_dfs)

                results_df = get_max_power_results(results_df)

                results_df["factor"] = results_df["praat"] / results_df["chakra"]
                factors.append(results_df["factor"].values)

                number_of_results = len(results_df)

                if verbose:
                    print(f"Number of results:\t{number_of_results}")
                if number_of_results < min_number_of_results:
                    continue

                number_of_results = len(results_df)

                if verbose:
                    print(f"Number of results after filter:\t\t{number_of_results}")
                if number_of_results < min_number_of_results:
                    continue
                
                fundamentals_c_p_d_y = []
                fundamentals_c_p_d_x = []
                legend = ["Praat", "CHATTER"]
                title = f"{type_files} -  CHATTER vs. Praat"
                title_cor_base = f"{type_files} Corelation -  Praat vs. CHATTER"


                results_columns = ["praat", "chakra"]
                results_time = ["Time_s", "t"]

                if do_drs:
                    title = f"{title} vs. DRS"
                    title_cor = f"{title_cor_base} vs. DRS"

                    results_columns.append("freq-DRS")
                    results_time.append("t-DRS")
                    legend.append("DRS")

                for result_column in results_columns:
                    fundamentals_c_p_d_y.append(
                                                results_df[result_column].values  
                                               )
                for result_t in results_time:
                    fundamentals_c_p_d_x.append(
                                                results_df[result_t].values  
                                               )

                plot_pearson_coeffs(                                                     # Plot the Fundamentals Chatter vs. Praat.
                                    title = title,
                                    base_path = base_path,
                                    xs = fundamentals_c_p_d_x,
                                    ys = fundamentals_c_p_d_y,
                                    max_x = max_time,
                                    max_y = max_frequency,
                                    lgd = legend,
                                    x_label = "Time [s]",
                                    y_label = "Frequency [Hz]",
                                    show_plots = show_plots,
                                    save_plots = save_plots
                                    )

                target_factors = np.arange(0.1, 1.1, 0.1)
                treshold = 0.05

                for target_factor in target_factors:
                    mask = np.abs(results_df["factor"].values - target_factor) <= treshold
                    targeted_results_df = results_df[mask]

                    n_samples = len(targeted_results_df)

                    if n_samples < min_number_of_results:                                # Skip those with too little values in.
                        continue
                    
                    title_factor = f"{title} - {target_factor}"
                    title_factor_cor = f"{title_cor_base} - {target_factor}"
                    max_chatter_factor = max(targeted_results_df["chakra"].values * target_factor) + 1
                    max_praat_factor = max(targeted_results_df["praat"].values) + 1
                    max_frequency_factor = max(max_chatter_factor, max_praat_factor)
                    

                    plot_pearson_coeffs(                                                     # Plot the Fundamentals Chatter vs. Praat.
                                        title = title_factor,
                                        base_path = base_path,
                                        xs = [
                                              targeted_results_df["Time_s"].values,
                                              targeted_results_df["t"].values
                                             ],
                                        ys = [
                                              targeted_results_df["praat"].values,
                                              targeted_results_df["chakra"].values * target_factor   
                                             ],
                                        max_x = max_time,
                                        max_y = max_frequency_factor,
                                        lgd = legend,
                                        x_label = "Time [s]",
                                        y_label = "Frequency [Hz]",
                                        show_plots = show_plots,
                                        save_plots = save_plots
                                       )

                    plot_pearson_coeffs(                                                     # Plot the correlation between Praat & Chakra.
                                        title = title_factor_cor,
                                        base_path = base_path,
                                        xs = [targeted_results_df["praat"].values],
                                        ys = [targeted_results_df["chakra"].values * target_factor],
                                        max_x = max_praat_factor,
                                        max_y = max_frequency_factor,
                                        lgd = ["CHATTER", "DRS"],
                                        x_label = "Praat [Hz]",
                                        y_label = "CHATTER [Hz]",
                                        show_plots = show_plots,
                                        save_plots = save_plots
                                       )

                
                if do_drs:
                    plot_pearson_coeffs(                                                     # Plot the correlation between Praat & Chakra.
                                        title = title_cor,
                                        base_path = base_path,
                                        xs = [
                                              results_df["praat"].values,
                                              results_df["praat"].values
                                             ],
                                        ys = [
                                              results_df["chakra"].values,
                                              results_df["freq-DRS"].values
                                             ],
                                        max_x = max_frequency,
                                        max_y = max_frequency,
                                        lgd = ["CHATTER", "DRS"],
                                        x_label = "Praat [Hz]",
                                        y_label = "CHATTER & DRS [Hz]",
                                        show_plots = show_plots,
                                        save_plots = save_plots
                                       )
                
                plot_pearson_coeffs(                                                     # Plot the correlation between Praat & Chakra.
                                    title = title_cor_base,
                                    base_path = base_path,
                                    xs = [results_df["praat"].values],
                                    ys = [results_df["chakra"].values],
                                    max_x = max_frequency,
                                    max_y = max_frequency,
                                    x_label = "Praat [Hz]",
                                    y_label = "CHATTER [Hz]",
                                    show_plots = show_plots,
                                    save_plots = save_plots
                                    )
                             
                if is_FND:                                                               # If it is FND, we plot the resonances.
                    if (not do_drs):                                                     # If have no yet DRS, we calculate it.
                        drs_df = get_fundamental_from_drs(
                                                          extended_file,
                                                          m_out_path,
                                                          verbose = verbose  
                                                         )

                    bn = base_name_no_ext.split(os.sep)[-1]    
                    title = f"Resonances - {bn}"
                    plot_path = f"{base_path}_-_Resonances.{img_ext}"

                    min_freq = drs_df["frequency"].min() - 1                             # Ad 1 Hz for better visability.
                    max_freq = 15e2

                    fpt.plot_resonances(                                                 # Plot the resonances.
                                        drs = drs_df,
                                        marker = "power",
                                        title = title,
                                        output_path = plot_path,
                                        scale = 10_000,
                                        min_freq = min_freq,
                                        max_freq = max_freq,
                                        save = save_plots,
                                        show = show_plots
                                       )

                results_df.to_csv(results_path)
                results.append(results_path)
    
        amount_of_results = len(results)
        there_are_results = amount_of_results > 0

        if do_coeffs and there_are_results:
            for index in tqdm(range(0, 5), desc = "Analysing different P.O.V.s", colour="blue"):
                analyse_results(
                                results = results,
                                file_type = type_files,
                                type_analysis = index,
                                verbose = verbose
                               )
    except Exception as e:
        h.print_errror(filename, function_name, e)
    
    return lists_of_results_values
# >>>>>>>>>> END MAIN <<<<<<<<<<

if __name__ == "__main__":
    show_plots = False
    save_plots = True
    verbose = False
    # types_files = ["FND", "FORM"]
    # do_coeffs = False

    # indexes_used_path = h.concat_paths(output_path, "indexes_used.json")
    # indexes_used_exists = pers.check_if_file_exists(indexes_used_path)
    # indexes_used = json.load(open(indexes_used_path, "r")) if indexes_used_exists else []

    # # main_DRS(run_hot = False, run_light = False)
    # for type_files in tqdm(types_files, desc = "Processing Types", colour="green"):
    #     main_results(
    #                  type_files = type_files,
    #                  show_plots = show_plots,
    #                  save_plots = save_plots,
    #                  verbose = verbose,
    #                  indexes_used = indexes_used
    #                 )
    
    # if len(empty_datasets) > 0:
    #     empty_dataset_path = h.concat_paths(output_path, f"empty_datasets_{type_files}.json")
    #     with open(empty_dataset_path, "w") as f:
    #         json.dump(empty_datasets, f)
        
    #     print(f"The following haven nothing ∈ their {type_files} Datastet\nCHECK THIS\n{len(empty_datasets)}")

    female_voice = os.path.join(output_path, "DR1", "DR1", "FAKS0", "SA1_base.csv")
    male_voice = os.path.join(output_path, "DR1", "DR1", "MDAB0", "SA1_base.csv")
    file_todo = [female_voice, male_voice]

    for file in file_todo:
        plot_better_resonance(
                              input_path = file,
                              show_plots = show_plots,
                              save_plots = save_plots
                             )