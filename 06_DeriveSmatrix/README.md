
# derive_Smatrix()

This R function computes a species-level metabolic transformation matrix (S-matrix) by multiplying a KO-by-species table with an Enzymatic Metabolite Matrix (EMM).

The resulting S-matrix represents the predicted metabolic potential of each microbial species in a community, inferred from their annotated KEGG Orthologs (KOs) and the known metabolic reaction network encoded in the EMM matrix.

This function implements the **Predicted Relative Metabolomic Turnover (PRMT)** approach as described by:

> Larsen PE, Field D, Gilbert JA. *Predicted Relative Metabolomic Turnover (PRMT): determining metabolic turnover from a coastal marine metagenomic dataset*. Microb Inform Exp. 2011 Jun 14;1(1):4. doi: [10.1186/2042-5783-1-4](https://doi.org/10.1186/2042-5783-1-4)

## Dependencies

- R, tested on R 4.4.2
- No special packages required

## Usage

```r
derive_Smatrix(
    emm_path,
    spe_by_kos_path,
    output_dir = ".",
    output_prefix = "SmatrixAtSpeciesLevelResolution"
)
```

### Arguments

- `emm_path`: Path to the `.rda` file containing the `EMM.mat` object (KO-metabolite matrix).
- `spe_by_kos_path`: Path to a tab-separated `.txt` file of the KO-by-species matrix (e.g., KO counts or binary presence/absence).
- `output_dir`: Directory to store output files (default: current working directory).
- `output_prefix`: Prefix for output filenames (default: `SmatrixAtSpeciesLevelResolution`).

## Outputs

Two `.csv` files will be created:

1. `<output_prefix>ToBeCleaned.csv` – the raw product matrix (may contain zero rows/columns)
2. `<output_prefix>.csv` – cleaned version with zero-only rows/columns removed

If any KOs from the `kosBYspe` input file are not present in the EMM matrix, a warning will be issued listing the missing KOs. These are automatically excluded from the computation, and only the shared subset is used.

## Example

```r
derive_Smatrix(
  emm_path = "EMM.mat.rda",
  spe_by_kos_path = "ko_by_species.txt",
  output_dir = "output",
  output_prefix = "MySmatrix"
)
```
