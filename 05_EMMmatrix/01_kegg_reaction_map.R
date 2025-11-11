kegg_reaction_map <- function(
    out_dir = "kgml_files",
    output_file = "reaction_mapformula.txt",
    processed_reactions = "processed_reactions.RDS",
    unique_reactions = "unique_pathways.RDS",
    sleep_time = 1
) {
  
  library(KEGGREST)
  library(pathview)
  library(XML)
  
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  
  #1) Get the list of all possible reactions
  reaction_list <- keggList("reaction")
  reaction_ids <- names(reaction_list)
  
  #2) Get the list of all KEGG metabolic pathways
  pathway_list <- keggList("pathway/ko")
  pathway_ids <- gsub("path:map", "", names(pathway_list))
  
  pathways_df <- data.frame(
    ID = gsub("ko", "", pathway_ids),
    Name = as.character(pathway_list),
    stringsAsFactors = FALSE
  )
  
  #3) Download files for the reaction_mapformula.txt
  # Due to a limited number of queries, the function has been adjusted to continue from the last processed index.
  if (file.exists(processed_reactions)) {
    processed <- readRDS(processed_reactions)
  } else {
    processed <- list(index = 1, all_pathways = character())
  }
  
  for (i in processed$index:length(reaction_ids)) {
    rid <- reaction_ids[i]
    try({
      rxn <- keggGet(rid)[[1]]
      if (!is.null(rxn$PATHWAY)) {
        rn_ids <- names(rxn$PATHWAY)
        rn_ids <- gsub("rn", "", rn_ids)
        processed$all_pathways <- c(processed$all_pathways, rn_ids)
      }
      processed$index <- i + 1
      saveRDS(processed, processed_reactions)
    }, silent = TRUE)
    Sys.sleep(sleep_time)
  }
  
  unique_pathways <- unique(processed$all_pathways)
  saveRDS(unique_pathways, unique_reactions)
  
  
  download.kegg(
    pathway.id = pathway_ids,
    species = "ko",
    file.type = "xml",
    kegg.dir = out_dir
  )
  
  #4) Extraction of the equation for each reaction and each pathway
  files <- list.files(out_dir, pattern = "\\.xml$", full.names = TRUE)
  output_lines <- c()
  
  for (file in files) {
    doc <- xmlParse(file)
    root <- xmlRoot(doc)
    
    pathway_id <- gsub("ko|\\.xml", "", basename(file))
    reactions <- getNodeSet(root, "//reaction")
    
    for (rxn in reactions) {
      reaction_names <- xmlGetAttr(rxn, "name")
      reaction_ids <- unlist(strsplit(reaction_names, " "))
      reaction_ids <- gsub("rn:|gl:", "", reaction_ids)
      
      direction <- xmlGetAttr(rxn, "type", default = "reversible")
      direction_symbol <- ifelse(direction == "reversible", "<=>", "=>")
      
      substrates <- xpathSApply(rxn, "substrate", xmlGetAttr, "name")
      products <- xpathSApply(rxn, "product", xmlGetAttr, "name")
      
      if (length(substrates) > 0 && length(products) > 0) {
        substrate_id <- paste(gsub("cpd:", "", substrates), collapse = " + ")
        product_id <- paste(gsub("cpd:", "", products), collapse = " + ")
        
        for (rid in reaction_ids) {
          line <- paste0(rid, ": ", pathway_id, ": ", substrate_id, " ", direction_symbol, " ", product_id)
          output_lines <- c(output_lines, line)
        }
      }
    }
  }
  
  output_lines <- sort(unique(output_lines))
  writeLines(output_lines, output_file)
  cat("File", output_file, "was created and contain ", length(output_lines), "reactions.\n")
  
}
