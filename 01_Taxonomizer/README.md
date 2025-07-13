# prepare_ID()

## Description

The `prepare_ID()` function maps bacterial species names to their corresponding taxonomic IDs (taxIDs) using taxonomizr R package. It reads a list of bacterial names, verifies input format, optionally create the database, and creates outputs:
- Unique taxIDs 
- Bacterial bames without matching taxID
- Duplicate taxID with corresponding species names
- Optionally the taxonomic database

## System Requirements

- R (≥ 3.0.0), tested on R 4.4.2

## Installation

The function automatically installs and loads the taxonomizr package if not already installed. Optionally is created the taxonomic database.

## Usage

```r
prepare_ID(work_dir, 
           bacteria_file, 
           db_file = "accessionTaxa.sql",
           output = "txid.txt",
           fail_output = "missing_ID.txt",
           dup_output = "duplicate_ID.txt",
           make_db = FALSE)
```
## Parameters

- **work_dir** – Path to the working directory containing the input file and possibly the database.  
- **bacteria_file** – File with bacterial species names (one per line, e.g., “Genus species”).  
- **db_file** – Filename of the SQLite taxonomy database (default: “accessionTaxa.sql”).  
- **output** – Filename for output file containing unique taxIDs (default: “txid.txt”).  
- **fail_output** – Filename for output file listing bacterial names with missing taxIDs (default: “missing_ID.txt”).  
- **dup_output** – Filename for output file listing duplicate taxIDs and their species names (default: “duplicate_ID.txt”).  
- **make_db** – Logical flag to create the taxonomy database using prepareDatabase() if set to TRUE (default: FALSE).  

## Input File Format (bacterial_file)

Input file should be plain text file with one bacterial name per line. Each name must contain at least two parts: genus and species (e.g., *Escherichia coli*). Bacterial names can’t include taxonomic prefixes like s__ or g__.

### Example

```
Escherichia coli
Staphylococcus aureus
Bacillus subtilis
```

## Output files

- **Output**: Unique taxonomic IDs assigned to input species. Duplicates and missing values are removed.  
- **Fail_output**: Species names that could not be assigned any taxID.  
- **Dup_output**: TaxIDs that correspond to multiple species names, with list of those species.  

## Example

```r
prepare_ID(
  work_dir = "data/",
  bacteria_file = "data/bacteria_list.txt",
  db_file = "accessionTaxa.sql",
  make_db = TRUE
)
```

