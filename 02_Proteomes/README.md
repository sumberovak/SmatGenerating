# Proteome Downloader
This repository contains two scripts designed to download proteomes from NCBI using **Entrez Direct (E-utilities)** (`esearch`, `efetch`).  
The input is a text file containing NCBI Taxonomy IDs (one per line).  
The workflow supports multiple download rounds, ensuring robust and complete retrieval of all protein FASTA files.

## Requirements
- Pearl
- Bash
- Entrez Direct (E-utilities)

## Input
- A plain text file with one NCBI taxonomy ID per line.

## Output
-  Proteomes downloaded in fasta format in a defined folder.
-  Work file `current_ids.txt` containing IDs processed in the current round.
-  Work file `removed_ids.txt` with IDs whose FASTA files were empty and deleted in last run.
-  Work file `missing_ids.txt` with IDs that were not downloaded yet.

## download_proteome.pl
 Perl script that downloads protein FASTA files from NCBI for each taxonomy ID.
 ### Workflow:
 - Reads the list of taxonomic IDs from the input file.
 - Builds an NCBI Entrez query.
 - Runs `esearch` and `efetch` to download all protein sequences in FASTA format.
 - Saves each output file as `output.<TAXID>.fasta`.

## run_download.sh
Bash wrapper that automates repeated download attempts, removes empty files, and identifies missing proteomes.
