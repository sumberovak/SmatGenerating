prepare_db <- function(work_dir, db_file = "accessionTaxa.sql", force = FALSE) {
  
  # Ensure taxonomizr is available
  if (!require("taxonomizr", quietly = TRUE)) {
    install.packages("taxonomizr", repos = "https://cran.r-project.org")
  }
  library(taxonomizr)
  
  # Build full path to the database file
  db_path <- file.path(work_dir, db_file)
  
  # Create working directory if it does not exist
  if (!dir.exists(work_dir)) {
    dir.create(work_dir, recursive = TRUE)
  }
  
  # Check if the database exists
  if (file.exists(db_path)) {
    
    if (!force) {
      message("Database already exists: ", db_path)
      
      # Stop here if force = FALSE
      return(invisible(NULL))  
    } else {
      
      # Warn and ask for confirmation
      warning("WARNING: Database already exists and will be overwritten!")
      confirm <- readline(prompt = "Type 'yes' to confirm overwrite: ")
      
      if (tolower(confirm) != "yes") {
        message("Operation canceled by user.")
        
        # Stop here if user says no
        return(invisible(NULL))  
      }
    }
  }
  
  # Create database
  message("Creating accessionTaxa database at: ", db_path)
  prepareDatabase(db_path)
  message("The database was successfully created.")

  return(db_path)
}
