library(KEGGREST)
library(pathview)
library(XML)

setwd("/mnt/ces-hsm/000020-Shares/999990-rcxag/Projects/2_Infrastructure/1_Bioinformatics/Tools/16S_PRMT/DATABASE_202505")

#1) Ziskani listu vsech moznych reakci
reaction_list <- keggList("reaction")
reaction_ids <- names(reaction_list)  # Např. "R00001", "R00002", ... "R13555"


#2) Ziskani listu vsech KEGG metabolickych drah
pathway_list <- keggList("pathway/ko")
pathway_ids <- gsub("path:map", "", names(pathway_list))

pathways_df <- data.frame(
  ID = pathway_ids,
  Name = as.character(pathway_list),
  stringsAsFactors = FALSE
)
head(pathways_df)


#3) Stazeni KGML soubory potrebne pro vytvoreni reaction_mapformula.txt
#all_pathways <- c()
#z duvodu omezeneho poctu dotazu upravena funkce, at pokracuje od posledniho indexu, ktery probehl
save_file <- "processed_reactions.RDS"

# Pokud soubor existuje, načti již zpracované ID
if (file.exists(save_file)) {
  processed <- readRDS(save_file)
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
    saveRDS(processed, save_file)
  }, silent = TRUE)
  Sys.sleep(1)
}


unique_pathways <- unique(processed$all_pathways) #odstraneni duplicit
saveRDS(unique_pathways, "unique_pathways.RDS")

pathway_ids <- gsub("ko", "", pathway_ids)
length(intersect(unique_pathways, pathway_ids))
setdiff(unique_pathways, pathway_ids)
#dir.create("kgml_files", showWarnings = FALSE)
# Stazeni KGML souborů
# Seznam KEGG drah (např. z keggList("pathway"))
#unique_pathways <- c("00010", "00330", "01100") # příklad
download.kegg(
  pathway.id = pathway_ids,
  species = "ko",
  file.type = "xml",
  kegg.dir = "kgml_files"
)







#4) Vytazeni rovnice pro kazdou reakci a kazdou pathway
kgml_dir <- "kgml_files"
output_file <- "reaction_mapformula_202507.txt"

# Inicializace výstupního seznamu
output_lines <- c()

# Zpracování všech XML souborů
files <- list.files(kgml_dir, pattern = "\\.xml$", full.names = TRUE)


# for (file in files) {
#   doc <- xmlParse(file)
#   root <- xmlRoot(doc)
#   
#   # Získání ID dráhy ze jména souboru
#   pathway_id <- gsub("ko|\\.xml", "", basename(file))
#   
#   # Najdi všechny reakce
#   reactions <- getNodeSet(root, "//reaction")
#   
#   for (rxn in reactions) {
#     reaction_id <- xmlGetAttr(rxn, "name")
#     reaction_id <- gsub("rn:", "", reaction_id)
#     
#     direction <- xmlGetAttr(rxn, "type", default = "reversible")
#     direction_symbol <- ifelse(direction == "reversible", "<=>", "=>")
#     
#     substrates <- xpathSApply(rxn, "substrate", xmlGetAttr, "name")
#     products <- xpathSApply(rxn, "product", xmlGetAttr, "name")
#     
#     if (length(substrates) > 0 && length(products) > 0) {
#       substrate_id <- paste(gsub("cpd:", "", substrates), collapse = " + ")
#       product_id <- paste(gsub("cpd:", "", products), collapse = " + ")
#       
#       line <- paste0(reaction_id, ": ", pathway_id, ": ", substrate_id, " ", direction_symbol, " ", product_id)
#       output_lines <- c(output_lines, line)
#     }
#   }
# }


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
cat("Soubor", output_file, "byl vytvoren s", length(output_lines), "reakcemi.\n")







# Stazeni compounds listu
library(KEGGREST)
compound_ids <- keggList("compound")
head(compound_ids)





# 
# 
# 
# # Vytáhni rovnice pro každou reakci
# # POZOR: může trvat dlouho – je jich >10 000
# reaction_formulas <- sapply(reaction_ids, function(id) {
#   entry <- tryCatch(keggGet(id)[[1]], error = function(e) NULL)
#   if (!is.null(entry) && !is.null(entry$EQUATION)) {
#     return(entry$EQUATION)
#   } else {
#     return(NA)
#   }
#   
#   Sys.sleep(0.5)
# })
# 
# 
# 
# #"R00434" "C00044 <=> C00942 + C00013"
# reaction_formulas[names(reaction_formulas[is.na(reaction_formulas)])] <- sapply(names(reaction_formulas[is.na(reaction_formulas)]), function(id) {
#   entry <- tryCatch(keggGet(id)[[1]], error = function(e) NULL)
#   if (!is.null(entry) && !is.null(entry$EQUATION)) {
#     return(entry$EQUATION)
#   } else {
#     return(NA)
#   }
# })
# 
# length(names(reaction_formulas[is.na(reaction_formulas)]))
# reaction_formulas["R00434"]
# 
# save(reaction_ids, reaction_list, reaction_formulas, file = "ReactionsKEGG.Rdata")
# 
# 
# 
# # Výsledný dataframe
# reaction_df <- data.frame(
#   reaction_id = reaction_ids,
#   equation = reaction_formulas,
#   stringsAsFactors = FALSE
# )
# 
# # Uložení do souboru – podobný formát jako reaction_mapformula.lst
# write.table(reaction_df, file = "reaction_mapformula_202505.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# 
# 
# 

