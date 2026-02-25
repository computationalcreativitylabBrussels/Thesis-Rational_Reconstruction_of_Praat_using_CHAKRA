# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
import os
import parselmouth

import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns

import helpers as h
# >>>>>>>>>> END IMPORTS <<<<<<<<<<

# >>>>>>>>>>>   CONSTANTS   <<<<<<<<<<
sns.set()

plt.rcParams["figure.figsize"] = (12, 8)
plt.rcParams['figure.dpi'] = 100

filename = h.get_file_name(__file__)
data_path = h.concat_paths(".", "Data")
# >>>>>>>>>> END CONSTANTS <<<<<<<<<<

# >>>>>>>>>>   PLOTTING   <<<<<<<<<<
def plot_sound(snd, output_path: str, show:bool=True, save:bool=False) -> None:
    """
    `plot_spectrogram` will plot the spectogram of the given sound-fragment `snd`.

    ---

    :param snd:          The parselmouth sound-object.
    :param output_path:  The path to save the plot.
    :param show:         `show = True`\tShow the plot.
    :param save:         `save = False`\t`Save the plot.

    ---

    :returns None:       Plots the spectogram.
    """

    try:
        plt.figure()

        plt.plot(snd.xs(), snd.values.T)

        plt.xlim([snd.xmin, snd.xmax])
        plt.xlabel("time [s]")
        plt.ylabel("amplitude")

        plt.show() if show else None
        plt.savefig(output_path) if save else None
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)


def draw_spectrogram(spectrogram, dynamic_range = 70) -> None:
    """
    `draw_spectrogram` will plot the spectogram of the given spectrogram-object `spectrogram`.\n
    The dynamic range of the spectrogram is set to `dynamic_range`.

    ---

    :param spectrogram:    The parselmouth spectrogram-object.
    :param dynamic_range:  The dynamic range of the spectrogram.

    ---
    
    :returns None:         Plots the spectogram.
    """
    try:
        X, Y = spectrogram.x_grid(), spectrogram.y_grid()

        sg_db = 10 * np.log10(spectrogram.values)

        plt.pcolormesh(X, Y, sg_db, vmin=sg_db.max() - dynamic_range, cmap='afmhot')

        plt.ylim([spectrogram.ymin, spectrogram.ymax])
        plt.xlabel("time [s]")
        plt.ylabel("frequency [Hz]")
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)

def draw_intensity(intensity) -> None:
    """
    `draw_intensity` will plot the intensity of the given intensity-object `intensity`.\n

    ---

    :param intensity:  The parselmouth intensity-object.

    ---

    :returns None:     Plots the intensity.
    """

    try:
        plt.plot(intensity.xs(), intensity.values.T, linewidth=3, color='w')
        plt.plot(intensity.xs(), intensity.values.T, linewidth=1)

        plt.grid(False)
        plt.ylim(0)
        plt.ylabel("intensity [dB]")
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)

def draw_pitch(pitch) -> None:
    """
    `draw_pitch` will plot the pitch of the given pitch-object `pitch`.\n

    ---

    :param pitch:   The parselmouth pitch-object.

    ---

    :returns None:  Plots the pitch.
    """
    
    try:
        pitch_values = pitch.selected_array['frequency']
        pitch_values[pitch_values==0] = np.nan
        
        plt.plot(pitch.xs(), pitch_values, 'o', markersize=5, color='w')
        plt.plot(pitch.xs(), pitch_values, 'o', markersize=2)
        
        plt.grid(False)
        plt.ylim(0, pitch.ceiling)
        plt.ylabel("fundamental frequency [Hz]")
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)
 
def draw_formants(formant) -> None:
    """
    `draw_formants` plots the first three formant frequencies (F1, F2, F3) of the given formant object `formant`.

    ---

    :param formant: The Parselmouth Formant object.
    
    ---

    :returns None:  Plots the formant frequencies.
    """
    
    try:
        times = formant.ts()                                                             # Extract time in points.
        
        # Extract formant frequencies; unvoiced frames are set to NaN
        f1 = [formant.get_value_at_time(1, t) if formant.get_value_at_time(1, t) != 0 else np.nan for t in times]
        f2 = [formant.get_value_at_time(2, t) if formant.get_value_at_time(2, t) != 0 else np.nan for t in times]
        f3 = [formant.get_value_at_time(3, t) if formant.get_value_at_time(3, t) != 0 else np.nan for t in times]
        
        # Plot formant tracks
        plt.plot(times, f1, 'o', markersize=2, color='r', label='F1')
        plt.plot(times, f2, 'o', markersize=2, color='g', label='F2')
        plt.plot(times, f3, 'o', markersize=2, color='b', label='F3')
        
        plt.grid(False)
        plt.ylim(0, max(max(f1), max(f2), max(f3)) + 500)
        plt.xlabel("Time [s]")
        plt.ylabel("Frequency [Hz]")
        plt.legend()
        plt.title("Formant Tracks")
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)

def draw_spectogram_and_other(spectrogram, other_name, other, snd, output_path: str, show:bool=True, save:bool=False) -> None:
    """
    `draw_spectrogram_and_intensity` will plot the spectogram and intensity of the given spectrogram-object `spectrogram` and intensity-object `intensity`.\n

    ---

    :param spectrogram:  The parselmouth spectrogram-object.
    :param other_name:   The function of the other plot.
    :param other:        The other element tobe plotted.
    :param snd:          The parselmouth sound-object.
    :param output_path:  The path to save the plot.
    :param show:         `show = True`\tShow the plot.
    :param save:         `save = False`\t`Save the plot.

    
    ---

    :returns None:       Plots the spectogram and intensity.
    """

    try:
        plt.figure()

        draw_spectrogram(spectrogram)
        plt.twinx()
        other_name(other)

        plt.xlim([snd.xmin, snd.xmax])

        plt.show() if show else None
        plt.savefig(output_path) if save else None
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)
# >>>>>>>>>> END PLOTTING <<<<<<<<<<

# >>>>>>>>>>   MAIN   <<<<<<<<<<
def main(filename:str, todo:dict[str, bool], save:bool=False, show:bool=False, verbose:bool=False) -> None:
    """
    `main` will run the main function of this file. 
    This means that it will put the wanted file-extensions in a list and shown.

    ---

    :param filename:  The path to the file to process.
    :param todo:      A dictionary with keys "sound", "intensity", "pitch" and "formants".
    :param save:      `save = False`\t`Save the plot.`
    :param show:      `show = False`\tShow the plot.
    :param verbose:   `verbose = False`\tVerbose mode.

    ---

    :returns None:    Runs the main function.
    """

    try:
        filename = os.path.abspath(filename)

        snd = parselmouth.Sound(filename)
        snd_part = snd.extract_part(
                                    from_time = 0.5,
                                    to_time = 1.5,
                                    preserve_times = True
                                   )

        input_path = os.path.dirname(filename)
        pure_filename_with_extension = os.path.splitext(filename)[-1]
        pure_filename = pure_filename_with_extension.split(".")[0]
        output_path = os.path.join(input_path, "output")

        if todo["sound"]:
            sound_plot = os.path.join(output_path, f"{pure_filename}-sound.png")
            sound_part_plot = os.path.join(output_path, f"{pure_filename}-sound_part.png")

            plot_sound(snd, sound_plot, show, save)
            plot_sound(snd_part, sound_part_plot, show, save)

        spectogram = snd.to_spectrogram()

        if todo["intensity"]:
            intensity_plot = os.path.join(output_path, f"{pure_filename}-intensity.png")
            intensity = snd.to_intensity()

            draw_spectogram_and_other(spectogram, draw_intensity, intensity, snd)
        if todo["pitch"]:
            pitch_plot = os.path.join(output_path, f"{pure_filename}-pitch.png")
            pitch = snd.to_pitch()

            print(pitch)    if verbose else None                                         # Return pitch here. TODO: TOCHK: How does it determine slides & synchronise with Chakra.

            draw_spectogram_and_other(
                                      spectrogram = spectogram,
                                      other_name = draw_pitch,
                                      other = pitch,
                                      snd = snd,
                                      output_path = pitch_plot,
                                      show = show,
                                      save = save
                                     )
        if todo["formants"]:
            formants_plot = os.path.join(output_path, f"{pure_filename}-formants.png")
            formant_burg = snd_part.to_formant_burg()

            draw_spectogram_and_other(spectogram, draw_formants, formant_burg, snd_part)
    except Exception as e:
        h.print_errror(filename, h.get_function_name(), e)
# >>>>>>>>>> END MAIN <<<<<<<<<<

if __name__ == "__main__":
    filename = "SA1.WAV"
    full_path = h.concat_paths(data_path, filename)
    todo = {"sound": True, "intensity": False, "pitch": True, "formants": False}
    save = False
    show = False
    verbose = False

    main(full_path, todo, save, show, verbose)