# KEGG Reaction Map Generator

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
# Load necessary libraries
library(KEGGREST)
library(pathview)
library(XML)

# Run the function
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

## Dependencies

- `KEGGREST`
- `pathview`
- `XML`

## Output

- **reaction_mapformula.txt**: Contains reaction IDs, pathway IDs, and reaction formulas.
- **processed_reactions.RDS**: Stores the index of the last processed reaction.
- **unique_pathways.RDS**: Stores all unique pathway IDs found.
- **KGML/XML files**: Downloaded KEGG pathway files in the specified directory.

