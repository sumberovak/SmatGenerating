
# parameters of the source function: kos_to_rxns_file, reaction_info_file = "", save_out = T, kolist = kolist, out_prefix= ""
# some details follow
#' Get KEGG reaction and KO info in a specific format
#'
#' @data.table and KEGGREST are needed
#' @ still partially dependent from KEGGREST
#' @param kos_to_rxns_file is an additional file containing full reaction info from the KEGG database http://rest.kegg.jp/link/reaction/ko
#' @param save_out: save output as an Rdata file named "KeggReactions.rda"
#' @param out_prefix: optional; a string that can be used as label for the analyis one is performing (the name of a dataset, a date...)
#' @return An R object with 4 components: a list of KOs, a list of Reaction IDs, a list of associated reaction info, and a table linking KOs to reactions
#' @usage all_kegg = get_kegg_reaction_info(kos_to_rxns_file, reaction_info_file = "", save_out = T, kolist = kolist, out_prefix="DAVID_ds" )


get_kegg_reaction_info = function(kos_to_rxns_file, reaction_info_file = "", save_out = T, kolist , out_prefix= ""){


#where does this file (kos_to_rxns_file) come from?
## kos_to_rxns file http://rest.kegg.jp/link/reaction/ko
# in the wrapper function Step1 I do
#kos_to_rxns_file = fread("kos_rxns", header=F)
# at last check October 2019
#dim(kos_to_rxns_file)
#[1] 10805     2 


# this KEGGEREST based statement is still working in October 2019
all_kegg = list(KOs = gsub("ko:","",names(KEGGREST::keggList("ko")), fixed=T),
                      Reactions = gsub("rn:", "", names(KEGGREST::keggList("reaction")), fixed = T))
      
#> str(all_kegg,max.level=1)
#List of 2
# $ KOs      : chr [1:23021] "K00001" "K00002" "K00003" "K00004" ...
# $ Reactions: chr [1:11289] "R00001" "R00002" "R00004" "R00005" ...
# last check October 2019                      
                      
all_kegg = list(KOs = kos_to_rxns_file[,sort(unique(KO))], Reactions = kos_to_rxns_file[order(Rxn)][,unique(Rxn)])

#the following commented KEGGREST based statement does not work anymore so I have bypassed the problem by manually download the file ko from http://rest.kegg.jp/link/reaction/ko

#problematic statement based on KEGGREST kos_to_rxns = get_kegg_reaction_links(all_kegg$Reactions)

# what was doing? the association bw ko and the reactions:
#   > kos_to_rxns
#[[1]]
# rn:R00005   rn:R00005 
#"ko:K01457" "ko:K14541" 

    
 if(!identical(kolist, "")){ #if we only want specific KOs)
      kos_to_rxns = kos_to_rxns_file[KO %in% kolist]
      all_kegg$KOs = all_kegg$KOs[all_kegg$KOs %in% kolist]
      all_kegg$Reactions = all_kegg$Reactions[all_kegg$Reactions %in% kos_to_rxns[,Rxn]]
}

# this other KEGGREST based statement works but it is very slow! It generate the list Reaction_info

all_kegg$Reaction_info = lapply(all_kegg$Reactions, function(x){
return(KEGGREST::keggGet(x)[[1]]) }) 

cat("Done downloading reaction info!\n")
  
all_kegg$kos_to_rxns = kos_to_rxns_file

## Save output

if(save_out) save(all_kegg, file = paste0(out_prefix, "_KeggReactions.rda"))
  return(all_kegg)
}
#all_kegg = get_kegg_reaction_info(kos_to_rxns_file, reaction_info_file = "", save_out = T, kolist = kolist) 
#
## end of all_kegg 







