prepare_ID <- function(
    work_dir,
    bacteria_file,
    db_file,
    output = "txid.txt",
    fail_output = "missing_ID.txt",
    dup_output = "duplicate_ID.txt"
) {
  
  # Check if packages are installed; if not, install them
  if (!require("taxonomizr")) {
    install.packages("taxonomizr", repos = "https://cran.r-project.org")
  }
  if (!require("rentrez")) {
    install.packages("rentrez", repos = "https://cran.r-project.org")
  }
  
  library(taxonomizr)
  library(rentrez)
  
  # Build full file paths based on working directory
  output <- file.path(work_dir, output)
  fail_output <- file.path(work_dir, fail_output)
  dup_output <- file.path(work_dir, dup_output)
  
  # Read bacterial names from input file and trim whitespace
  bacteria <- trimws(readLines(bacteria_file))
  
  # Warn and remove blank lines from input
  if (any(bacteria == "")) {
    warning("Blank lines removed from input.")
    bacteria <- bacteria[bacteria != ""]
  }
  
  # Prevent names with taxonomic prefixes like 's__' or 'g__'
  if (any(grepl("^s__", bacteria) | grepl("^[a-z]__\\S+", bacteria))) {
    stop("Remove taxonomic prefixes (e.g. s__).")
  }
  
  # Stop if the specified taxonomy database file does not exist
  if (!file.exists(db_file)) {
    stop("Database file not found: ", db_file)
  }
  
  # NCBI fallback function
  get_taxid_ncbi <- function(name) {
    Sys.sleep(0.4)
    res <- tryCatch(
      entrez_search(db = "taxonomy", term = name),
      error = function(e) NULL
    )
    if (is.null(res) || length(res$ids) == 0) {
      return(NA_character_)
    }
    res$ids[1]
  }
  
  # Retrieve taxonomic IDs (taxIDs) for each bacterial name using the taxonomizr database or NCBI
  ids <- sapply(bacteria, function(x) {
    
    cat("Processing: ", x, "\n")
    
    id1 <- tryCatch(getId(x, db_file), error = function(e) NA_character_)
    if (!is.na(id1)) return(id1)
    
    id2 <- get_taxid_ncbi(x)
    return(id2)
  })
  
  # Count and report how many names failed to get an ID
  message("Number of missing ID: ", sum(is.na(ids)))
  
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
  tab <- table(ids_no_na)
  dup_ids <- names(tab[tab > 1])
  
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
  
  return(ids)
}
