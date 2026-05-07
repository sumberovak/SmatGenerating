
# derive_Smatrix()

This R function computes a species-level metabolic transformation matrix (S-matrix) by multiplying a KEGG matrix with an EMM matrix.

The resulting S-matrix represents the predicted metabolic potential of each microbial species in a community, inferred from their annotated KEGG Orthologs (KOs) and the known metabolic reaction network encoded in the EMM matrix.

This function implements the **Predicted Relative Metabolomic Turnover (PRMT)** approach as described by:

> Larsen, P. E., Collart, F. R., Field, D., Meyer, F., Keegan, K. P., Henry, C. S., McGrath, J., Quinn, J., & Gilbert, J. A. (2011). Predicted Relative Metabolomic Turnover (PRMT): determining metabolic turnover from a coastal marine metagenomic dataset. Microbial Informatics and Experimentation, 1(1), 4. https://doi.org/10.1186/2042-5783-1-4

## Dependencies

- R, tested on R 4.4.2
- No special packages required

## Usage

```r
derive_Smatrix(
    emm_path,
    spe_by_kos_path,
    output_dir = ".",
    output_prefix = "Smatrix"
)
```

### Arguments

- `emm_path`: Path to the `.rda` file containing the `ko_cmpd_matrix` object (KO-compound matrix).
- `spe_by_kos_path`: Path to a tab-separated file of the KEGG matrix (binary presence/absence matrix).
- `output_dir`: Directory to store output files (default: current working directory).
- `output_prefix`: Prefix for output filenames (default: `Smatrix`).

## Outputs

Two `.tsv` files will be created:

1. `<output_prefix>ToBeCleaned.tsv` – the raw S matrix (may contain zero rows/columns)
2. `<output_prefix>.tsv` – cleaned S matrix with zero-only rows/columns removed

- If any KOs from the KEGG matrix are not present in the EMM matrix, a warning is issued and the missing KOs are additionally written to a text file (`missing_KOs.txt`) in the output directory. These are automatically excluded from the computation, and only the shared subset is used.

## Description
- The function first verifies that EMM matrix and KEGG matrix files exist.
- If the output directory does not exist, it is created automatically.
- The function identifies KOs from the KEGG matrix that are missing from the EMM matrix and issues a warning for unmatched entries.
- Only shared KOs between both matrices are retained for downstream analysis.

## Notes
- If no shared KOs are found between the KEGG matrix and EMM matrix, the function stops with an error.
- Missing KOs are excluded automatically after warning.

## Example

```r
derive_Smatrix(
  emm_path = "ko_cmpd_matrix.rda",
  spe_by_kos_path = "kegg_binary_matrix.txt",
  output_dir = "output",
  output_prefix = "Smatrix"
)
```
