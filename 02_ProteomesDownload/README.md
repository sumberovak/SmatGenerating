# Proteome Downloader
This repository contains two scripts designed to download proteomes from NCBI using [**NCBI Datasets Command Line Tool**](https://www.ncbi.nlm.nih.gov/datasets/) and custom automation workflow written i Pearl and Bash.  

> O’Leary, N. A., Cox, E., Holmes, J. B., Anderson, W. R., Falk, R., Hem, V., Tsuchiya, M. T. N., Schuler, G. D., Zhang, X., Torcivia, J., Ketter, A., Breen, L., Cothran, J., Bajwa, H., Tinne, J., Meric, P. A., Hlavina, W., & Schneider, V. A. (2024b). Exploring and retrieving sequence and metadata for species across the tree of life with NCBI Datasets. Scientific Data, 11(1), 732. https://doi.org/10.1038/s41597-024-03571-y

The pipeline retrieves protein FASTA files for a list of NCBI Taxonomy IDs and iteratively retries missing entries until all available proteomes are downloaded or no further progress can be made.

## Requirements

### Software
* Perl
* Bash

### NCBI dependency
* **NCBI Datasets Command Line Tool (v2)**
  - Installation guide: https://www.ncbi.nlm.nih.gov/datasets/docs/v2/command-line-tools/download-and-install/
  - It is recommended to install the tool in a dedicated environment (e.g. Conda/Mamba) and ensure that the `datasets` command is available in `$PATH`.

## Overview
The workflow consists of:
1. A Perl script (`download_proteomes.pl`) that downloads proteomes using the **NCBI Datasets CLI**
2. A Bash wrapper (`run_download.sh`) that manages iterative execution, failure tracking, and convergence-based stopping

All dataset selection parameters (e.g. NCBI API key, assembly source, assembly level) follow the official specifications of the **NCBI Datasets CLI**.

## Input
- A plain text file (`.txt`) with one NCBI taxonomy ID per line.

```
562
1280
851
```

## Output
-  `proteome_<taxid>_protein.faa` – protein FASTA file per taxonomy ID
-  `current_ids.txt` – IDs processed in the current iteration
-  `missing_ids.txt` – IDs not yet successfully retrieved
-  `unresolved_ids.txt` – IDs with no detectable progress after iteration convergence
Temporary archives and extraction directories are removed automatically.

---

## download_proteomes.pl
 Perl script that downloads protein FASTA files from **NCBI Datasets CLI** for each taxonomy ID.
 ### Workflow:
 - Reads taxonomy IDs from input file
 - Builds `datasets download genome taxon` command for each ID
 - Applies optional filters: `NCBI API key`, `assembly source`, `assembly level`
 (see the documentation: https://www.ncbi.nlm.nih.gov/datasets/docs/v2/)
 - Uses `--include protein` to retrieve protein sequences
 - Extracts `.zip` archives and locates protein.faa
 - Copies protein FASTA file into a standardized output format
 - Removes temporary files after processing
 - Introduces a delay between requests to respect NCBI server load

---

## run_download.sh
Bash wrapper that automates repeated download attempts, removes empty files, and identifies missing proteomes.

### Workflow:
- Initializes working directory and input list
- Executes `download_proteomes.pl` script iteratively on remaining IDs
- Tracks successfully downloaded proteomes
- Removes empty or invalid outputs
- Identifies missing IDs after each iteration
- Stops when all IDs are successfully processed, or no improvement is detected between iterations
- Writes unresolved IDs for manual inspection

### Example usage
```
run_download \
    <WORKDIR> \
    <TAXID_LIST> \
    <PERL_SCRIPT> \
    [API_KEY] \
    [SCOPE] \
    [ASSEMBLY_LEVEL]
```
