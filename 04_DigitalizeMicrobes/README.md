
# buildKEGGMatrix() Function

`buildKEGGMatrix` is an R function designed to process `.annot` files containing KEGG ortholog information and build a binary presence/absence matrix summarizing whether each KEGG ortholog is present (`1`) or absent (`0`) in each taxon. The function reads multiple `.annot` files from a specified directory, counts KEGG ortholog occurrences and converts them into binary values, and outputs a matrix with KEGG IDs as rows and taxon IDs as columns.

## Installation

This function requires the `hash` package. If necessary, the library will be installed automatically.

## Usage

```r
buildKEGGMatrix(input_dir, output_file, save_files = TRUE, verbose = TRUE)
```

## Parameters

- **input_dir** - Path to the directory containing `.annot` files.
- **output_file** - Path (including filename) where the output matrix will be saved as a tab-separated file.
- **save_files** - Whether to save the binary matrix and hash table to disk (default: TRUE).
- **verbose** - Whether to print progress messages during processing (default: TRUE).

## Description

- A binary matrix with KEGG ortholog IDs as row names and taxon IDs as column names.
- The function expects filenames in the format: `proteome_<taxonID>.faa.annot`, where `<taxonID>` is extracted as the numeric taxon identifier.
- The function reads each `.annot` file, counts KEGG orthologs (strings starting with "K") in the 4th column.
- Make sure `.annot` files have at least 4 columns; files with fewer columns are skipped with a warning.
- It builds a composite hash key combining taxon ID and KEGG ID to count occurrences.
- After constructing the count matrix, all non-zero values are converted into `1` (presence), while zero values remain `0` (absence).
- Outputs a binary matrix with unique KEGG IDs as rows and taxon IDs as columns.
- If `save_files = TRUE`, a `.rda` file containing the internal hash table will also be saved alongside the matrix.

## Example

```r
# Assuming you have .annot files in "data/annotations"
binary_matrix <- buildKEGGMatrix("data/annotations", "output/kegg_binary_matrix.txt")

# View the binary matrix
print(binary_matrix)
```
