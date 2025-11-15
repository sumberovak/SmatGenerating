# kegg_reaction_map()

This R function `kegg_reaction_map` downloads KEGG pathway XML files, extracts reaction equations, and generates a comprehensive reaction map.

## Features

- Downloads KEGG pathway XML files for the `ko` (KEGG Orthology) species.
- Extracts reactions with substrates, products, and directionality.
- Saves a reaction map in a text file (`reaction_mapformula.txt`).
- Supports resuming from the last processed reaction to handle query limits.
- Saves intermediate data for processed reactions and unique pathways.

## Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `out_dir` | Directory to save downloaded KGML/XML files | `"kgml_files"` |
| `output_file` | Output text file containing reaction formulas | `"reaction_mapformula.txt"` |
| `processed_reactions` | RDS file to store progress of processed reactions | `"processed_reactions.RDS"` |
| `unique_reactions` | RDS file to store unique pathways | `"unique_pathways.RDS"` |
| `sleep_time` | Time in seconds to wait between KEGG API calls | `1` |

## Usage

```r
kegg_reaction_map(
  out_dir = "kgml_files",
  output_file = "reaction_mapformula.txt",
  processed_reactions = "processed_reactions.RDS",
  unique_reactions = "unique_pathways.RDS",
  sleep_time = 1
)
```

- The function will create a directory with downloaded XML files.
- The reaction map will be saved in the specified `output_file`.
- Intermediate progress is saved in `processed_reactions` to resume if interrupted.
- Unique pathway IDs are saved in `unique_reactions`.

## Required R packages

- `KEGGREST`
- `pathview`
- `XML`

## Output

- **reaction_mapformula.txt**: Contains reaction IDs, pathway IDs, and reaction formulas.
- **processed_reactions.RDS**: Stores the index of the last processed reaction.
- **unique_pathways.RDS**: Stores all unique pathway IDs found.
- **KGML/XML files**: Downloaded KEGG pathway files in the specified directory.

## Workflow
```mermaid
flowchart LR

    A[Download reactions from KEGG] --> B[Download metabolic pathways from KEGG]
    B --> C[Download KGML files from KEGG]
    C --> D[Assign reactions to pathways]
    D --> E[Extract reactions, Determine reaction direction, Extract substrates & products]
    E --> F[Combine into final equations]
```
---
# kegg_reaction_info()

The R function `kegg_reaction_info` downloads KEGG Orthology (KO) and Reaction information, creating a KO–Reaction mapping table and saving metadata.

## Features

- Downloads all KOs and Reactions from KEGG.
- Retrieves detailed information for each reaction.
- Optionally filters for a subset of KOs.
- Creates a KO–Reaction mapping table.
- Saves metadata and output in R data files.

## Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `out_prefix` | Directory or prefix path for saving output files | `""` |
| `save_out` | Save the final KO–Reaction mapping output | `TRUE` |
| `save_metadata` | Save intermediate metadata (all KOs and reactions info) | `TRUE` |
| `ko_subset` | Optional file path containing a text file of KOs to filter | `NULL` |

## Usage

```r
kegg_data <- kegg_reaction_info(
  out_prefix = "path/to/output/directory",
  save_out = TRUE,
  save_metadata = TRUE,
  ko_subset = "path/to/ko_subset.txt"
)
```

- `kegg_data` contains:
  - `KOs`: List of all KOs (filtered if `ko_subset` is provided).
  - `Reactions`: List of all KEGG Reactions.
  - `Reaction_info`: Detailed information for each reaction.
  - `kos_to_rxns`: KO–Reaction mapping table.

## Required R packages

- `KEGGREST`
- `data.table`

## Notes
- If only some KOs need to be used, they can be defined in `ko_subset.txt`, where each KO will be on a separate line.

## Output

- **KeggReactions.rda**: Final KO–Reaction mapping saved if `save_out = TRUE`.
- **all_kegg_metadata_1.Rdata**: Metadata including KOs, Reactions, and Reaction info.
- **all_kegg_metadata_2.Rdata**: Metadata including KO–Reaction mapping table.
- All output files are saved in the specified `out_prefix` directory.

## Workflow
```mermaid
flowchart LR

    A[Download all KOs from KEGG] --> B[Download metadata for each reaction from KEGG]
    B --> C[Assign KOs to reactions]
```
---
# build_EMMmatrix()

The R function `build_EMMmatrix` constructs a KO–Compound (EMM) matrix by integrating KEGG reactions, EC numbers, KO mappings, and BRENDA database information. It leverages a set of utility functions (`utils.R`) for parsing and normalizing compounds, reactions, and stoichiometry.

## Features

- Loads and expands KEGG compound and glycan tables with synonyms.
- Processes KEGG reactions and extracts enzyme EC numbers, reaction equations, stoichiometry, and directionality.
- Downloads KO–EC mappings from KEGG.
- Integrates BRENDA database to infer reaction direction when KEGG information is ambiguous.
- Builds a compound–KO role table and collapses stoichiometry to generate a KO–Compound matrix.
- Saves all intermediate datasets and final matrix.

## Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `utils` | Path to `utils.R` file containing helper functions | required |
| `kegg_reactions` | Path to R data file containing KEGG reactions data: `KeggReactions.rda` (from `kegg_reaction_info()`) | required |
| `reaction_mapformula` | Path to reaction map text file: `reaction_mapformula.txt` (from `kegg_reaction_map()`) | required |
| `out_prefix` | Directory prefix for saving intermediate and final outputs | `""` |

## Usage

```r
ko_cmpd_matrix <- build_EMMmatrix(
  utils = "path/to/utils.R",
  kegg_reactions = "path/to/KeggReactions.rda",
  reaction_mapformula = "path/to/reaction_mapformula.txt",
  out_prefix = "path/to/output/directory"
)
```

- The function returns a matrix (`ko_cmpd_matrix`) with KOs as rows and compounds as columns.
- Intermediate files saved in `out_prefix` include KEGG compounds, expanded synonyms, KO–EC mappings, BRENDA tables, and compound–KO role tables.

## Required 
### R packages
- `data.table`
- `KEGGREST`
- `brendaDb`
- `stringr`
### Other
- `utils.R` (contains custom parsing and helper functions)

## Notes
- If you encounter problems with `DownloadBrenda()`, try `hotfix_collect_inf()` (see line 90 in `03_build_EMMmatrix.R`).

## `utils.R`
The utilities provide:
- Loading and normalizing KEGG compounds and glycans.
- Expanding compound synonyms.
- Parsing stoichiometric terms and reaction sides.
- Safe wrappers for KEGG API queries.
- Functions for extracting and inferring reaction direction using BRENDA.
- Functions for building the compound–EC role table.

Ensure `utils.R` is sourced correctly to provide these helper functions.

### Functions:
#### Preparation of a KEGG list of compounds and synonyms
- **`get_kegg_compound_table()`** - loads all KEGG compounds and glycans and returns a
data table
- **`expand_kegg_compound_synonyms()`** - splits KEGG compound names into synonyms and normalizes each synonym
- **`create_name_to_cid_lookup()`** - creates a mapping *normalized compound names → KEGG compound ID*

#### Reaction Equation Parsing
- **`parse_stoich_term()`** - parses a single stoichiometric term into compound ID, coefficient, and
polymer expression
- **`split_plus_outside_parens()`** - splits reaction sides by `"+"` (ignoring plus signs inside
parentheses)
- **`parse_equation_side()`** - parses left or right side of a KEGG equation
- **`eval_coef()`** -evaluates stoichiometric expressions containing `"n"`

#### Direction from BRENDA database
- **`infer_direction_from_brenda()`** - infers reaction direction using BRENDA substrate/product tables, strict
and relaxed matching, and scoring

#### Safe wrappers and helper functions for working with equations
- **`safe_kegg_get()` / `safe_kegg_link()`** - wrappers with retry logic for KEGG API calls
- **`safe_QueryBrenda()`** - safe wrapper for `QueryBrenda()`
- **`.split_equation()`** - detects reaction direction from equation (`=>` or `<=>`)
- **`.extract_cg_ids()`** - extracts KEGG C/G identifiers from an equation side
- **`load_pathway_prior()`** - parses `reaction_mapformula.txt` to extract reaction IDs, equations,
direction, and compounds
- **`hotfix_collect_inf()`** - use when there is a problem with the `DownloadBrenda()`

#### Main Function: `build_cmpd_ec_role_table()`
- the core function linking EC → reaction → compounds → role → stoichiometry → direction → evidence source

##### Workflow:
- **1. Retrieve KEGG enzyme entry**
- **2. Retrieve KEGG reactions linked to the EC**
- **3. Determine reaction direction (priority cascade)**
	-  **KEGG reaction equation**
	- **KEGG enzyme substrate/product**
	-  **BRENDA inference**
	- **Pathway priors**
	- **Fallback: ambiguous**

- **4. Assign Reaction Roles**
- **5. EC Without Reactions**

##### Output:
- a tidy table with EC, Reaction_ID, Compound, Role, Stoichiometry,
Direction, Confidence, Source, Equation

## Output

- **ko_cmpd_matrix.rdata**: The final KO–Compound matrix.
- **Intermediate files**:
  - `kegg_cmpds.rdata`: KEGG compound table.
  - `kegg_compounds_df_exp.rdata`: Expanded compound synonyms.
  - `ec_map.rdata`: KO–EC mapping table.
  - `brenda_tbl.rdata`: Parsed BRENDA database.
  - `cmpd_ko_role_table_combined.rdata`: Combined compound–KO role table.

The function provides a robust workflow to integrate multi-source biochemical data into a structured EMM matrix suitable for downstream analysis.

## Workflow
```mermaid
flowchart LR

    A[Load KeggReactions.rda] --> B[Create table with coefficients, reaction direction, left and right compounds]
    B --> C[Download EC-KO maps from KEGG]
    C --> D[Download and load Brenda database]
    D --> E[Load reaction_mapformula.txt]
    E --> F[Run build_cmpd_ec_role_table function to process each EC, Combine EC results into a list]
    F --> G[Merge EC with KO and build the EMM matrix]
```
