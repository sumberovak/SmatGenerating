derive_Smatrix <- function(
    emm_path,
    spe_by_kos_path,
    output_dir = ".",
    output_prefix = "SmatrixAtSpeciesLevelResolution"
) {
  
  # Check if input files exist, stop execution with an error message if not
  if (!file.exists(emm_path)) stop("The specified EMM matrix file does not exist.")
  if (!file.exists(spe_by_kos_path)) stop("The specified KO-by-species file does not exist.")
  # Create the output directory if it does not already exist
  if (!dir.exists(output_dir)) {
    dir.create(output_dir, recursive = TRUE)
    message("Output directory '", output_dir, "' was created.")
  }
  
  # Load the EMM matrix from an RData file 
  load(emm_path)  
  cat("Dimensions EMM.mat:", dim(EMM.mat), "\n")
  
  # Read the species-by-KOs table (KO counts or presence per species)
  speBYkos.df <- read.table(spe_by_kos_path, sep = "\t", header = TRUE, check.names = FALSE)
  kosBYspe <- t(as.matrix(speBYkos.df))
    
  # Check the existence of KOs in the EMM matrix
  missing_kos <- setdiff(colnames(kosBYspe), colnames(EMM.mat))
  if (length(missing_kos) > 0) {
    warning("The following KOs from kosBYspe do not occur in EMM.mat:\n",
            paste(missing_kos, collapse = ", "))
  }
  
  # Find common KOs (columns) between the KO/species matrix and EMM matrix
  shared_kos <- intersect(colnames(kosBYspe), colnames(EMM.mat))
  if (length(shared_kos) == 0) stop("No common KOs between data and EMM.matrix.")
  
  # Subset both matrices to shared KOs
  reduced_kosBYspe <- kosBYspe[, shared_kos]
  reduced_EMM.mat <- EMM.mat[, shared_kos]
  
  # Multiply the EMM matrix by the KO/species matrix (after appropriate transposition)
  S.matrix <- as.matrix(reduced_EMM.mat) %*% as.matrix(t(reduced_kosBYspe))
  cat("Dimensions of the reduced S.matrix:", dim(S.matrix), "\n")
  
  # Save the raw (uncleaned) S matrix to file
  write.table(S.matrix, sep = "\t", row.names = TRUE, col.names = TRUE,
              file = file.path(output_dir, paste0(output_prefix, "ToBeCleaned.csv")))
  
  # Remove rows and columns with only zeros (no signal)
  Smatrix.cleaned <- S.matrix[rowSums(S.matrix) != 0, colSums(S.matrix) != 0]
  cat("Dimensions of the cleaned", dim(Smatrix.cleaned), "\n")
  
  # Save the cleaned S matrix to file
  write.table(Smatrix.cleaned, sep = "\t", row.names = TRUE, col.names = TRUE,
              file = file.path(output_dir, paste0(output_prefix, ".csv")))
  
  # Return cleaned matrix invisibly (won't print in console unless explicitly called)
  return(invisible(Smatrix.cleaned))
}

