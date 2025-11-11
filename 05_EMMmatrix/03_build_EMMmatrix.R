build_EMMmatrix <- function (utils, kegg_reactions, reaction_mapformula, out_prefix = "") {

  source(utils)
  
  # create output folder if it doesn't exist
  if (out_prefix != "" && !dir.exists(out_prefix)) {
    dir.create(out_prefix, recursive = TRUE)
  }
  
  ################################################################
  # Assembling important data structures to perform the building #
  ################################################################
  
  #Loading the KEGG compound table and extending it with synonyms
  kegg_cmpds <- get_kegg_compound_table()
  save(kegg_cmpds, file = file.path(out_prefix, "kegg_cmpds.rdata"))
  
  kegg_compounds_df_exp<-expand_kegg_compound_synonyms(kegg_cmpds)
  save(kegg_compounds_df_exp, file = file.path(out_prefix, "kegg_compounds_df_exp.rdata"))
  
  # Upload the kegg reactions table
  load(kegg_reactions)
  
  # adjusting format
  kegg_reactions_list <-all_kegg$Reaction_info
  kegg_rxn_dt <- rbindlist(lapply(kegg_reactions_list, function(entry) {
    if (is.null(entry$ENZYME) || is.null(entry$EQUATION)) return(NULL)
    
    equation <- entry$EQUATION
    reaction_id <- gsub('"', '', entry$ENTRY)
    
    # Determine directionality
    if (grepl(" <=> ", equation)) {
      is_uni <- FALSE
      split_str <- " <=> "
    } else if (grepl(" => ", equation)) {
      is_uni <- TRUE
      split_str <- " => "
    } else {
      return(NULL)  # unrecognized format
    }
    
    parts <- strsplit(equation, split_str)[[1]]
    
    if (length(parts) != 2) return(NULL)  # malformed equation
    
    left <- parse_equation_side(parts[1])
    right <- parse_equation_side(parts[2])
    
    data.table(
      EC = entry$ENZYME,
      Reaction_ID = reaction_id,
      Equation = equation,
      Is_Unidirectional = is_uni,
      Left_Compounds = list(left$compounds),
      Left_Coefficients = list(left$coefs),
      Right_Compounds = list(right$compounds),
      Right_Coefficients = list(right$coefs)
    )
  }), fill = TRUE)
  
  ### Downloading the EC_KO map ###
  
  url <- "https://rest.kegg.jp/link/ec/ko"
  destfile <- file.path(out_prefix, "kos_ecs.txt")
  download.file(url, destfile, method = "auto")  # or use method = "curl" if needed
  
  # Read it into a file and adjust the names
  ec_map <- fread(destfile, header = FALSE)
  names(ec_map) <- c("KO","EC")
  ec_map$KO <- gsub("ko:","",ec_map$KO)
  ec_map$EC <- gsub("ec:","",ec_map$EC)
  
  save(ec_map, file = file.path(out_prefix, "ec_map.rdata"))
  
  
  # Grab the enzymes
  ECs <- unique(ec_map$EC) 
  length(ECs)
  
  #####################################################
  ### Download and parse the latest BRENDA database ###
  #####################################################
  
  # download brenda (in newer brendaDb version)
  tmp <- DownloadBrenda() 
  brenda_tbl <- ReadBrenda(tmp)
  
  # If this does not work, giving an error, try:
  # hotfix_collect_inf()
  
  save(brenda_tbl, file = file.path(out_prefix, "brenda_tbl.rdata"))
  
  # Getting pathway reaction map formula
  kgml_prior_dt <- load_pathway_prior(reaction_mapformula)
  setkey(kgml_prior_dt, Reaction_ID)
  
  ################################
  # build the cmpd_ko_role_table #
  ################################
  
  # Resolve enzyme products and reactions
  cmpd_ko_role_table_list <- list()
  for (i in ECs) {
    result <- tryCatch({
      build_cmpd_ec_role_table(
        ECs = i,
        brenda_tbl = brenda_tbl,
        kegg_compounds_df_exp = kegg_compounds_df_exp,
        kegg_rxn_dt = kegg_rxn_dt,
        pathway_prior_dt = kgml_prior_dt,
        verbose = TRUE
      )
    }, error = function(e) {
      message("Error in batch ", i, ": ", conditionMessage(e))
      return(NULL)
    })
    
    cmpd_ko_role_table_list[[i]] <- result
  }
  
  cmpd_ko_role_table_combined <- rbindlist(cmpd_ko_role_table_list, fill = TRUE)
  save(cmpd_ko_role_table_combined, file = file.path(out_prefix, "cmpd_ko_role_table_combined.rdata"))
  
  
  ECs_missing <- setdiff(ECs, unique(cmpd_ko_role_table_combined$EC))
  
  #######################
  # CREATING EMM matrix #
  #######################
  
  # Make sure both are data.tables
  setDT(ec_map)
  setDT(cmpd_ko_role_table_combined)
  
  # Step 1: Join on EC
  joined <- merge(cmpd_ko_role_table_combined, ec_map, by = "EC", allow.cartesian = TRUE)
  
  # Step 2: Collapse duplicates by taking sum (if any) of stoichimetric values, n substituting by 1
  collapsed <- joined[, .(Value = sum(eval_coef(Stoichiometry,n=1)*SignCoef)), by = .(KO, Compound)]
  
  # Step 3: Reshape to wide matrix
  matrix_dt <- dcast(collapsed, KO ~ Compound, value.var = "Value", fill = 0)
  
  # Convert to matrix
  ko_cmpd_matrix <- as.matrix(matrix_dt[, -1, with = FALSE])
  rownames(ko_cmpd_matrix) <- matrix_dt$KO
  
  save(ko_cmpd_matrix, file = file.path(out_prefix, "ko_cmpd_matrix.rdata"))
  
  return(ko_cmpd_matrix)
}
