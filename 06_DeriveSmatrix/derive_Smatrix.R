derive_Smatrix <- function(
    emm_path,
    spe_by_kos_path,
    output_dir = ".",
    output_prefix = "Smatrix"
) {
  
  # Check if input files exist, stop execution with an error message if not
  if (!file.exists(emm_path)) stop("The specified EMM matrix file does not exist.")
  if (!file.exists(spe_by_kos_path)) stop("The specified KEGG matrix file does not exist.")
  # Create the output directory if it does not already exist
  if (!dir.exists(output_dir)) {
    dir.create(output_dir, recursive = TRUE)
    message("Output directory '", output_dir, "' was created.")
  }
  
  # Load the EMM matrix from an RData file 
  load(emm_path) 
  ko_cmpd_matrix <- t(ko_cmpd_matrix)
  cat("Dimensions EMM_matrix:", dim(ko_cmpd_matrix), "\n")
  
  # Read the KEGG matrix (KO presence or absence per species)
  kosBYspe <- read.table(spe_by_kos_path, sep = "\t", header = TRUE, check.names = FALSE)
  kosBYspe <- as.matrix(kosBYspe)
    
  # Check the existence of KOs in the EMM matrix
  missing_kos <- setdiff(rownames(kosBYspe), colnames(ko_cmpd_matrix))  
  if (length(missing_kos) > 0) {
    warning("The following KOs from KEGG matrix do not occur in EMM matrix:\n",
            paste(missing_kos, collapse = ", "))
    
    write.table(
      missing_kos,
      file = file.path(output_dir, "missing_KOs.txt"),
      quote = FALSE,
      row.names = FALSE,
      col.names = FALSE
    )
  }
  
  # Find common KOs (columns) between the KEGG matrix and EMM matrix
  shared_kos <- intersect(rownames(kosBYspe), colnames(ko_cmpd_matrix))
  if (length(shared_kos) == 0) stop("No common KOs between KEGG matrix and EMM matrix.")
  
  # Subset both matrices to shared KOs
  reduced_kosBYspe <- kosBYspe[shared_kos,]
  reduced_ko_cmpd_matrix <- ko_cmpd_matrix[, shared_kos]
  
  # Multiply the EMM matrix by the KEGG matrix (after appropriate transposition)
  S.matrix <- as.matrix(reduced_ko_cmpd_matrix) %*% as.matrix(reduced_kosBYspe)
  cat("Dimensions of the reduced S matrix:", dim(S.matrix), "\n")
  
  # Save the raw (uncleaned) S matrix to file
  write.table(S.matrix, sep = "\t", row.names = TRUE, col.names = TRUE,
              file = file.path(output_dir, paste0(output_prefix, "ToBeCleaned.tsv")))
  
  # Remove rows and columns with only zeros (no signal)
  Smatrix.cleaned <- S.matrix[rowSums(S.matrix) != 0, colSums(S.matrix) != 0]
  cat("Dimensions of the cleaned", dim(Smatrix.cleaned), "\n")
  
  # Save the cleaned S matrix to a file
  write.table(Smatrix.cleaned, sep = "\t", row.names = TRUE, col.names = TRUE,
              file = file.path(output_dir, paste0(output_prefix, ".tsv")))
  
  # Return cleaned matrix invisibly 
  return(invisible(Smatrix.cleaned))
}


