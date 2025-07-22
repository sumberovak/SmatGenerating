prepare_db <- function(work_dir, db_file = "accessionTaxa.sql", force = FALSE) {
  
  # Check if the 'taxonomizr' package is installed; install it if not
  if (!require("taxonomizr")) {
    install.packages("taxonomizr", repos = "https://cran.r-project.org")
  }
  
  # Load the package
  library(taxonomizr)
  
  # Build the full path to the database file
  db_path <- file.path(work_dir, db_file)
  
  # Create the working directory if it does not exist
  if (!dir.exists(work_dir)) {
    dir.create(work_dir, recursive = TRUE)
  }
  
  # Check if the database already exists and whether to overwrite it
  if (file.exists(db_path) && !force) {
    message("Database already exists: ", db_path)
  } else {
    message("Creating accessionTaxa database in: ", db_path)
    prepareDatabase(db_path)
  }
}
