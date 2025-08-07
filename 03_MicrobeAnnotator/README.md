# Functional Annotation of Microbial Proteomes using MicrobeAnnotator

This repository documents the usage of [**MicrobeAnnotator**](https://github.com/cruizperez/MicrobeAnnotator). **MicrobeAnnotator** is a comprehensive pipeline for functional annotation of microbial genomes. It integrates results from multiple reference databases, including KOfam, SwissProt, TrEMBL, and RefSeq, to generate a metabolic and functional profile of a given genome or proteome.

The aim was to obtain functional profiles of selected microorganisms, which were then used in the next step of the analysis.


## Requirements

### Programs:
- Aspera Connect
- One or more of the following alignment tools:
  - BLAST ≥ 2.11.0
  - DIAMOND ≥ 2.0.9
  - SWORD ≥ 1.0.4
- HMMER (installed via pip: `hmmer==0.1.0`)
- Python ≥ 3.6, < 3.8
- Mamba — a fast, drop-in replacement for Conda, used here for environment management and package installation.

### Python Modules:
- `attrs == 20.3.0`
- `biopython == 1.78`
- `matplotlib == 3.4.1`
- `pandas == 1.2.4`
- `psutil == 5.8.0`
- `pywget == 3.2`
- `requests == 2.25.1`
- `seaborn == 0.11.1`
"""


## Example Workflow Used in This Project

The following example demonstrates the specific workflow used in this project for preparing annotation databases and running MicrobeAnnotator on predicted protein sequences. 

### Steps:
1. Create a conda environment and install MicrobeAnnotator.
2. Build the annotation database using DIAMOND.
3. Prepare a list of input protein FASTA files.
4. Run MicrobeAnnotator with custom settings.

### Example

```bash
# Load mamba environment manager 
module add mambaforge

# Create environment and install MicrobeAnnotator
mamba create -n ma_env -c conda-forge -c bioconda -c defaults python=3.7 microbeannotator=2.0.5

mamba activate ma_env

# Build annotation database using DIAMOND
microbeannotator_db_builder \\
  -d /path/to/MicrobeAnnotator_DB \\
  -m diamond \\
  -t 16 \\
  --no_aspera

# List all FASTA input files
cd path/to/input/fasta/files
ls *.fasta > input_files.txt

# Run MicrobeAnnotator
microbeannotator \\
  -l input_files.txt \\
  -d /path/to/MicrobeAnnotator_DB \\
  -o ./annotation_results \\
  -m blast \\
  -p 5 \\
  -t 8
```

#### Main Parameters:
- `-l` : Input file listing all FASTA files to annotate (e.g., `input_files.txt`).
- `-d` : Path to the annotation database directory created by `microbeannotator_db_builder`.
- `-o` : Output directory where annotation results will be saved.
- `-m` : Alignment method used for homology search. Supported options include `blast`, `diamond`, and `sword`.
- `-p` : Number of parallel processes used by MicrobeAnnotator for annotation.
- `-t` : Number of threads used by the alignment tool.
- `--no_aspera` : Optional flag to disable Aspera Connect for database downloading.

## Outputs

The primary relevant output for downstream analysis is the `annotation_results/` directory, which contains annotation tables per file and the list of KO numbers present in the file.
