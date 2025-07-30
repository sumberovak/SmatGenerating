
# buildKEGGMatrix() Function

`buildKEGGMatrix` is an R function designed to process `.annot` files containing KEGG ortholog information and build a matrix summarizing the occurrence counts of KEGG orthologs (K numbers) per taxon. The function reads multiple `.annot` files from a specified directory, counts KEGG ortholog occurrences, and outputs a matrix with KEGG IDs as rows and taxon IDs as columns.

## Features

- Processes all `.annot` files in a specified directory.
- Extracts taxon IDs from filenames.
- Counts occurrences of KEGG ortholog IDs starting with "K".
- Builds a matrix summarizing counts per taxon.
- Optionally saves the resulting matrix and hash table.
- Verbose mode for progress reporting.

## Installation

This function requires the `hash` package. If necessary, the library will be installed automatically.


## Usage

```r
buildKEGGMatrix(input_dir, output_file, save_files = TRUE, verbose = TRUE)
```

### Parameters

- **input_dir** - Path to the directory containing `.annot` files.
- **output_file** - Path (including filename) where the output matrix will be saved as a tab-separated file.
- **save_files** - Whether to save the resulting matrix and hash table to disk (default: TRUE).
- **verbose** - Whether to print progress messages during processing (default: TRUE).

### Description

- A matrix of counts with KEGG ortholog IDs as row names and taxon IDs as column names.

## Details

- The function expects filenames in the format: `something.taxonID.something.annot`, where the second part (separated by `.`) is interpreted as the taxon ID.
- The function reads each `.annot` file, counts KEGG orthologs (strings starting with "K") in the 4th column.
- Make sure `.annot` files have at least 4 columns; files with fewer columns are skipped with a warning.
- It builds a composite hash key combining taxon ID and KEGG ID to count occurrences.
- Outputs a matrix with unique KEGG IDs as rows and taxon IDs as columns.
- If `save_files = TRUE`, a `.rda` file containing the internal hash table will also be saved alongside the matrix

## Example

```r
# Assuming you have .annot files in "data/annotations"
result_matrix <- buildKEGGMatrix("data/annotations", "output/kegg_matrix.txt")

# View the resulting matrix
print(result_matrix)
```
