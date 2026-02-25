module Speech
	# >>>>>>>>>>   IMPORTS   <<<<<<<<<<
	using Chakra
	using DataFrames
	using CSV

	push!(LOAD_PATH, ".")
	
	include("./Resonances.jl")
	# using Resonances
	# >>>>>>>>>> END IMPORTS <<<<<<<<<<

	function turn_file_into_chakra(file_path::String, meta_PHON_filepath::String, meta_WORD_filepath::String)
		"""
		`turn_file_into_chakra` will turn the given DRS file into a Chakra structure

		# Arguments

		- file_path:   The path to the DRS file

		# Returns

		-  sentences:  The sentences of the DRS file.
		-  FUND:       The FUND of the DRS file
		"""

		sentences = nothing
		FORM = nothing

		drs = Resonances.DRSHierarchy(file_path, 0)

		sliceHierarchy = drs.sliceHierarchy
		
		min_freq = 85.00 																 # Minimal Frequency potential f0 for Human Male.
		max_freq = 330.00 																 # Maximal Frequency potential f0 for Human Female.
		top = 1																		 	 # No top just take everything. Put on actual number to get top x.
		power_treshold = 1e-6
		window_size = 50.0															     # 0.15 = in cents.
		slice_power_treshold = 1e-5														 # Keep on 1e-5. res = 0.35

		FORM = Resonances.FORMHierarchy(
					  					file_path,
										top,
										window_size,
										power_treshold,
										slice_power_treshold,
										true,
										min_freq,
										max_freq
					 				   )

		return sentences, FORM
	end
end                                                                                      # End of the module.
