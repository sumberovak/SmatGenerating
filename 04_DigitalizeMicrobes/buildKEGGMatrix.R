buildKEGGMatrix <- function(input_dir, output_file, save_files = TRUE, verbose = TRUE) {

 if (!require("hash")) {
    install.packages("hash")
  }
  
  library(hash)
  
  # Find all .annot files in the input directory (using full paths)
  txt_files <- list.files(path = input_dir, pattern = "\\.annot$", full.names = TRUE)
  if (length(txt_files) == 0) {
    stop("No .annot file was found in the directory.")
  }
  
  # Initialize main hash table and vector of taxon IDs
  H <- hash()
  infoNCBItxnID_values <- c()
  
  # Iterate through each .annot file
  for (TXT_path in txt_files) {
    TXT <- basename(TXT_path)  
    #filename_parts <- strsplit(TXT, "\\.")[[1]]
    #infoNCBItxnID <- filename_parts[2]
    infoNCBItxnID <- sub(".*proteome_([0-9]+)\\.faa\\.annot.*", "\\1", TXT)
    
    if (!(infoNCBItxnID %in% infoNCBItxnID_values)) {
      infoNCBItxnID_values <- c(infoNCBItxnID_values, infoNCBItxnID)
    }
    
    h <- hash()
    df <- read.delim(TXT_path, header = TRUE, sep = "\t", quote = "", stringsAsFactors = FALSE, fill = TRUE)
    
    # Skip file if it has fewer than 4 columns
    if (ncol(df) < 4) {
      warning(paste("File", TXT, "does not contain the expected format. Skipped."))
      next
    }
    
    # Count KEGG ortholog occurrences (K numbers)
    for (i in 1:nrow(df)) {
      key <- df[i, 4]
      if (!is.na(key) && substr(key, 1, 1) == "K") {
        if (has.key(key, h)) {
          h[[key]] <- h[[key]] + 1
        } else {
          h[[key]] <- 1
        }
      }
    }
    
    # Store counts in the global hash table using composite keys (taxonID_KEGG)
    for (kokey in keys(h)) {
      superkey <- paste(infoNCBItxnID, kokey, sep = "_")
      if (verbose) cat("Adding:", superkey, "\n")
      H[[superkey]] <- h[[kokey]]
    }
  }
  
  # Extract unique KEGG keys (K numbers)
  my_vector <- keys(H)
  modified_vector <- sub(".*_(K.*)", "\\1", my_vector)
  key_vector <- unique(modified_vector)
  
  # Initialize result matrix (rows = KEGG IDs, columns = taxon IDs)
  matrix_data <- matrix(0, 
                        nrow = length(key_vector), 
                        ncol = length(infoNCBItxnID_values),
                        dimnames = list(key_vector, infoNCBItxnID_values))
  
  # Fill in the matrix using the global hash table
  for (i in seq_along(infoNCBItxnID_values)) {
    for (j in seq_along(key_vector)) {
      key <- paste(infoNCBItxnID_values[i], key_vector[j], sep = "_")
      if (has.key(key, H)) {
        matrix_data[key_vector[j], infoNCBItxnID_values[i]] <- H[[key]]
      }
    }
  }
  
  # Conversion to a binary matrix
  matrix_binary <- as.data.frame(ifelse(matrix_data == 0, 0, 1))
  
  # Save the hash object and matrix if save_files is TRUE
  if (save_files) {
    save(H, file = sub("\\.txt$", ".rda", output_file))  
    write.table(matrix_binary, file = output_file, sep = "\t", quote = FALSE)
    if (verbose) cat("Done. The output matrix has been saved to:", output_file, "\n")
  }
  
  # Return the matrix
  return(matrix_binary)
}
