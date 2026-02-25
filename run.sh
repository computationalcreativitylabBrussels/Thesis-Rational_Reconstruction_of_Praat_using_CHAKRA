#!/bin/bash

#SBATCH --mail-user=laurens.hein.f.devloo@vub.be
#SBATCH --mail-type=ALL

module load Python/

ENV="$./env"
reqs="$./Requirements.txt"
activation_path="$ENV/bin/activate"
script="$./DRS.py"

if [ ! -d "$ENV" ]; then                                             # First we create the environment if it does not already exist        
    echo "Creating virtual environment..."

    python -m venv $ENV
fi

source $activation_path/activate                                     # Activate the environment
pip install -r $reqs                                                 # Install the requirements

python $script                                                       # Run the script

deactivate

rm -rf $ENV                                                          # Delete the environment