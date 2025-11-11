get_kegg_reaction_info <- function(out_prefix= "", save_out = T, save_metadata = T, ko_subset = NULL) {
  
  if (!require("data.table")) {
    install.packages("data.table", repos = "https://cran.r-project.org")
  }
  
  library(data.table)
  
  # Step 1: Download all KOs and Reactions from KEGG
  all_kegg <- list(KOs = gsub("ko:","",names(KEGGREST::keggList("ko")), fixed=T),
                   Reactions = gsub("rn:", "", names(KEGGREST::keggList("reaction")), fixed = T))
  
  # Step 2: Download detailed reaction info for each Reaction
  all_kegg$Reaction_info <- lapply(all_kegg$Reactions, function(x){
    Sys.sleep(1)
    return(KEGGREST::keggGet(x)[[1]]) 
  }) 
  cat("Done downloading reaction info!\n")
  
  if(save_metadata) save(all_kegg, file = file.path(out_prefix, "all_kegg_metadata_1.Rdata"))
  
  # Step 3: Filter for specific KOs if ko_subset is provided
  if(!is.null(ko_subset)){ 
    kolist <- scan(ko_subset, what = character(), sep = "\n", quiet = TRUE)
    # Filter the list of KOs
    all_kegg$KOs <- all_kegg$KOs[all_kegg$KOs %in% kolist]
  }
  
  
  # Step 4: Create KO–Reaction mapping table
  ko_reaction_list <- list()
  for (ko in all_kegg$KOs) {
    try({
      entry <- keggGet(paste0("ko:", ko))[[1]]
      if (!is.null(entry$REACTION)) {
        reactions <- entry$REACTION
        for (rxn in names(reactions)) {
          ko_reaction_list[[length(ko_reaction_list)+1]] <- data.frame(KO=ko, Rxn=rxn)
        }
      }
    }, silent = TRUE)
    Sys.sleep(1)
  }
  if(length(ko_reaction_list) > 0) {
    ko_reaction_table <- rbindlist(ko_reaction_list)
  } else {
    ko_reaction_table <- data.table(KO=character(), Rxn=character())
  }
  
  colnames(ko_reaction_table) <- c("KO", "Rxn")
  all_kegg$kos_to_rxns <- ko_reaction_table
  if(save_metadata) save(all_kegg, file = file.path(out_prefix, "all_kegg_metadata_2.Rdata"))
  
  # Step 5: Save output if requested
  if(save_out) save(all_kegg, file = file.path(out_prefix, "KeggReactions.rda"))
  return(all_kegg)
}
