# Taxonomic ID Mapping with taxonomizr in R
## prepare_db()

The `prepare_db()` function creates a local taxonomy database (`accessionTaxa.sql`) required for mapping organism names to taxonomic IDs using the [`taxonomizr`](https://cran.r-project.org/package=taxonomizr) R package.

### Usage

```r
prepare_db(work_dir = "data/taxonomy", db_file = "accessionTaxa.sql", force = FALSE)
```

### Parameters
- **work_dir** -  Path to the directory where the database file will be stored (will be created if it does not exist).
- **db_file** - Name of the database file (default: `"accessionTaxa.sql"`).
- **force** - If `TRUE`, allows overwriting an existing database (user confirmation required) (default: `FALSE`). 

### Behavior

- If the database already exists and `force = FALSE`, the function will skip overwriting and exit silently.
- If `force = TRUE`, the user will be prompted to confirm overwriting the existing database.
- The function automatically downloads and builds the taxonomy database using `prepareDatabase()` from the `taxonomizr` package.
- Returns the full path to the created database file.

### Example

```r
db_path <- prepare_db(work_dir = "results/taxdb", force = TRUE)
```

---
## prepare_ID()

### Description

The `prepare_ID()` function maps bacterial species names to their corresponding taxonomic IDs (taxIDs) using a two-step strategy:

1. **Primary search:** local `taxonomizr` database (`accessionTaxa.sql`)
2. **Fallback search:** NCBI Taxonomy via the `rentrez` API if no local match is found

The function reads a list of bacterial names, verifies input format, and creates outputs:
- Unique taxIDs 
- Bacterial names without matching taxID
- Duplicate taxID with corresponding species names

### System Requirements

- R R (≥ 4.0.0 recommended), tested on R 4.4.2

### Dependencies

The function automatically installs and loads the `taxonomizr` and `rentrez` packages if not already installed.

### Usage

```r
prepare_ID(work_dir, 
           bacteria_file, 
           db_file,
           output = "txid.txt",
           fail_output = "missing_ID.txt",
           dup_output = "duplicate_ID.txt")
```
### Parameters

- **work_dir** – Path to the working/output directory where result files will be saved. 
- **bacteria_file** – File with bacterial species names (one per line, e.g., “Genus species”).  
- **db_file** – Path to the taxonomy database.  
- **output** – Filename for output file containing unique taxIDs (default: “txid.txt”).  
- **fail_output** – Filename for output file listing bacterial names with missing taxIDs (default: “missing_ID.txt”).  
- **dup_output** – Filename for output file listing duplicate taxIDs and their species names (default: “duplicate_ID.txt”).   

### Input File Format (bacterial_file)

- Input file should be plain text file with one bacterial name per line.
- Bacterial names can’t include taxonomic prefixes like s__ or g__.

#### Example

```
Escherichia coli
Staphylococcus aureus
Bacillus subtilis
```

### Output files

- **Output**: Unique taxonomic IDs assigned to input species. Duplicates and missing values are removed.  
- **Fail_output**: Species names that could not be assigned any taxID from either the local taxonomizr database or NCBI.  
- **Dup_output**: TaxIDs that correspond to multiple species names, with list of those species.  

### Example

```r
prepare_ID(
  work_dir = "data/",
  bacteria_file = "data/bacteria_list.txt",
  db_file = "data/accessionTaxa.sql"
)
```

### Notes

- In rare cases where a taxonomic identifier cannot be retrieved either from the local `taxonomizr` database or via the NCBI Taxonomy API, manual curation may be required. These unresolved cases are reported in the `fail_output` file and should be inspected individually to ensure correct taxonomic assignment.

