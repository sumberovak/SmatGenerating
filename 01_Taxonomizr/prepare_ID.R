prepare_ID <- function(work_dir, bacteria_file, db_file = "accessionTaxa.sql", 
                       output = "txid.txt",
                       fail_output = "missing_ID.txt",
                       dup_output = "duplicate_ID.txt",
                       make_db = TRUE) {
  
  # Check if 'taxonomizr' package is installed; if not, install it
  if (!require("taxonomizr")) {
    install.packages("taxonomizr", repos = "https://cran.r-project.org")
  }
  
  library(taxonomizr)
  
  # Build full file paths based on working directory
  db_file <- file.path(work_dir, db_file)
  output <- file.path(work_dir, output)
  fail_output <- file.path(work_dir, fail_output)
  dup_output <- file.path(work_dir, dup_output)
  
  # Optionally create the taxonomy database if requested
  if (make_db) {
    message("Creating accessionTaxa database in: ", db_file)
    prepareDatabase(db_file)
  }
  
  # Read bacterial names from input file and trim whitespace
  bacteria <- readLines(bacteria_file)
  bacteria <- trimws(bacteria)
  
  # Warn and remove blank lines from input
  if (any(bacteria == "")) {
    warning("Blank lines were found in the input file and were automatically removed.")
    bacteria <- bacteria[bacteria != ""]
  }
  
  # Check that each bacterial name contains at least two parts (Genus and Species)
  if (any(sapply(strsplit(bacteria, "\\s+"), length) < 2)) {
    stop("Some names do not contain at least two members (Genus and Species). Check the input file.")
  }
  
  # Prevent names with taxonomic prefixes like 's__' or 'g__'
  if (any(grepl("^s__", bacteria) | grepl("[a-z]{1}__", bacteria))) {
    stop("The input file contains taxonomic prefixes such as “s__”. Please remove them.")
  }
  
  # Stop if the specified taxonomy database file does not exist
  if (!file.exists(db_file)) {
    stop("The specified database file does not exist: ", db_file)
  }
  
  # Retrieve taxonomic IDs (taxIDs) for each bacterial name using the database
  ids <- sapply(bacteria, function(x) getId(x, db_file))
  
  # Count and report how many names failed to get an ID
  n_na <- sum(is.na(ids))
  message("Number of missing ID: ", n_na)
  
  # Save unique, non-missing taxIDs to the output file
  writeLines(unique(na.omit(ids)), output)
  message(paste0("The bacterial IDs were saved to a file: ", output))
  
  # Save bacterial names without taxIDs to the fail output file, if any
  fail_names <- bacteria[is.na(ids)]
  if (length(fail_names) > 0) {
    writeLines(unique(fail_names), fail_output)
    message("Bacteria without ID: ", fail_output)
  } else {
    message("All bacteria were assigned IDs.")
  }
  
  # Identify and report duplicate taxIDs (multiple species mapped to same ID)
  ids_no_na <- na.omit(ids)
  ids_table <- table(ids_no_na)
  dup_ids <- names(ids_table[ids_table > 1])
  
  if (length(dup_ids) > 0) {
    dup_list <- lapply(dup_ids, function(x) {
      paste(na.omit(bacteria[ids == x]), collapse = ", ")
    })
    output_lines <- paste0(dup_ids, ": ", unlist(dup_list))
    writeLines(output_lines, dup_output)
    message("Bacteria with duplicate ID ", dup_output)
  } else {
    message("No duplicate IDs found.")
  }
}
