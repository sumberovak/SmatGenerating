# Load required libraries
library(data.table)
library(brendaDb)
library(KEGGREST)
library(stringr)

# Loads all KEGG compounds and glycans and creates a data table with columns: compound_id (KEGG ID) and name (primary compound name)
get_kegg_compound_table <-function() {
  compound_list1 <- keggList("compound")  
  compound_list2 <- keggList("glycan")
  compound_dt <- data.table(
    compound_id = c(names(compound_list1),names(compound_list2)),
    name = c(tolower(trimws(unname(compound_list1))),tolower(trimws(unname(compound_list2))))
  )
  return(compound_dt)
}

# Splits compound names by separator and creates a normalized version of the name
expand_kegg_compound_synonyms <- function(kegg_compounds_df) {
  library(data.table)
  compound_dt <- as.data.table(kegg_compounds_df)
  compound_dt[, synonym := strsplit(name, ";\\s*")]
  compound_dt <- compound_dt[, .(synonym = unlist(synonym)), by = compound_id]
  compound_dt[, norm_synonym := tolower(gsub("[^a-zA-Z0-9]", "", synonym))]
  return(compound_dt)
}

# Creates a named vector that allows assigning a normalized compound name to a KEGG identifier
create_name_to_cid_lookup <- function(expanded_df) {
  lookup_vec <- setNames(expanded_df$compound_id, expanded_df$norm_synonym)
  return(lookup_vec)
}

# Parse single compound term into (coefficient, compound_id)
parse_stoich_term <- function(term) {
  term <- str_squish(term)
  
  # optional front coefficient (expr), then C/G id and optional rear (polymer) bracket
  m <- str_match(term,
                 "^(?:\\(([^)]*)\\)|([+-]?[0-9n.+-]+))?\\s*(C\\d{5}|G\\d{5})\\s*(?:\\(([^)]*)\\))?$"
  )
  if (is.na(m[1,1])) return(NULL)
  
  coef_raw    <- if (!is.na(m[1,2])) m[1,2] else m[1,3]
  compound    <- m[1,4]
  polymer_raw <- m[1,5]
  
  # normalizes expressions (no spaces, empty -> "1")
  norm <- function(x, default_one = TRUE) {
    if (is.na(x) || x == "") {
      if (default_one) "1" else NA_character_
    } else gsub("\\s+", "", x)
  }
  
  coef_expr    <- norm(coef_raw, default_one = TRUE)
  polymer_expr <- norm(polymer_raw, default_one = FALSE)
  
  # optional: numeric only for purely numeric coefficients
  is_num <- function(e) !grepl("n", e, ignore.case = TRUE) && grepl("^[-+]?\\d+(?:\\.\\d+)?$", e, perl = TRUE)
  coef_num <- if (is_num(coef_expr)) as.numeric(coef_expr) else NA_real_
  
  list(
    compound     = compound,
    coef_expr    = coef_expr,     
    coef_num     = coef_num,      
    polymer_expr = polymer_expr   
  )
}

# Splits the reaction string by the '+' character outside parentheses (to not split n+1 stoich term)
split_plus_outside_parens <- function(s) {
  s <- trimws(s)
  chars <- strsplit(s, "", fixed = TRUE)[[1]]
  out <- character()
  buf <- character()
  depth <- 0L
  for (ch in chars) {
    if (ch == "(") {
      depth <- depth + 1L
      buf <- c(buf, ch)
    } else if (ch == ")") {
      depth <- max(0L, depth - 1L)
      buf <- c(buf, ch)
    } else if (ch == "+" && depth == 0L) {
      term <- trimws(paste0(buf, collapse = ""))
      if (nzchar(term)) out <- c(out, term)
      buf <- character()
    } else {
      buf <- c(buf, ch)
    }
  }
  term <- trimws(paste0(buf, collapse = ""))
  if (nzchar(term)) out <- c(out, term)
  out
}

# Parse entire side of the equation (left or right)
parse_equation_side <- function(side_str) {
  terms  <- split_plus_outside_parens(side_str)
  parsed <- Filter(Negate(is.null), lapply(terms, parse_stoich_term))
  list(
    compounds     = vapply(parsed, `[[`, "", "compound"),
    coefs         = vapply(parsed, `[[`, "", "coef_expr"),
    polymer_exprs = vapply(parsed, function(x) ifelse(is.null(x$polymer_expr), NA_character_, x$polymer_expr), "")
  )
}


## infer direction from brenda
infer_direction_from_brenda <- function(
    ec,
    left_compounds,          # CIDs (Cxxxxx/Gxxxxx) from KEGG reaction LEFT side
    right_compounds,         # CIDs (Cxxxxx/Gxxxxx) from KEGG reaction RIGHT side
    sp_tbl,                  # brenda_tbl$interactions$substrate.product for this EC
    name_to_cid_lookup       # named vector: names = normalized KEGG synonyms, values = C/G IDs
){
  # guards
  if (is.null(sp_tbl) || nrow(sp_tbl) == 0) {
    return(data.frame(Direction = "unknown", Confidence = "unknown", stringsAsFactors = FALSE))
  }
  if (length(left_compounds) == 0 && length(right_compounds) == 0) {
    return(data.frame(Direction = "unknown", Confidence = "unknown", stringsAsFactors = FALSE))
  }
  
  # normalizers (string -> key)
  norm_strict <- function(x) tolower(gsub("[^a-zA-Z0-9]", "", x))
  norm_simple <- function(x) {
    x <- tolower(x)
    x <- gsub("\\b(alpha|beta)\\b|-|\\b(d|l)\\b\\-?", "", x)
    gsub("[^a-z0-9]", "", x)
  }
  
  # map a character vector of names -> unique set of C/G IDs from lookup
  map_names_to_cids <- function(nms, lookup, normalizer = norm_strict) {
    if (length(nms) == 0) return(character())
    keys <- normalizer(nms)
    hits <- unname(lookup[keys])
    hits <- hits[!is.na(hits)]
    unique(hits)
  }
  
  # extract all BRENDA names from the table (we’ll aggregate across rows)
  split_plus <- function(x) unlist(strsplit(x, " \\+ ", fixed = TRUE))
  br_sub_names <- unique(na.omit(unlist(lapply(sp_tbl$substrate, split_plus))))
  br_prod_names <- unique(na.omit(unlist(lapply(sp_tbl$product,   split_plus))))
  
  # strict mapping
  br_sub_cids_strict  <- map_names_to_cids(br_sub_names,  name_to_cid_lookup, norm_strict)
  br_prod_cids_strict <- map_names_to_cids(br_prod_names, name_to_cid_lookup, norm_strict)
  
  # simple mapping (fallback)
  br_sub_cids_simple  <- map_names_to_cids(br_sub_names,  name_to_cid_lookup, norm_simple)
  br_prod_cids_simple <- map_names_to_cids(br_prod_names, name_to_cid_lookup, norm_simple)
  
  decide_direction <- function(left, right, br_sub, br_prod) {
    # require that ALL left compounds are seen as substrates AND ALL right compounds as products
    left_as_sub   <- all(left  %in% br_sub)
    right_as_prod <- all(right %in% br_prod)
    left_as_prod  <- all(left  %in% br_prod)
    right_as_sub  <- all(right %in% br_sub)
    
    if (left_as_sub && right_as_prod && !(left_as_prod || right_as_sub)) {
      return(c("forward","moderate"))
    }
    if (left_as_prod && right_as_sub && !(left_as_sub || right_as_prod)) {
      return(c("reverse","moderate"))
    }
    return(c("ambiguous","low"))
  }
  
  # Pass 1: strict
  res1 <- decide_direction(left_compounds, right_compounds,
                           br_sub_cids_strict, br_prod_cids_strict)
  
  # If still ambiguous/unknown, Pass 2: simple
  res <- res1
  if (res1[1] == "ambiguous") {
    res2 <- decide_direction(left_compounds, right_compounds,
                             br_sub_cids_simple, br_prod_cids_simple)
    res <- res2
  }
  
  # If still ambiguous, use overlap scoring (looser)
  if (res[1] == "ambiguous") {
    # scores using both strict+simple pools
    br_sub_all  <- unique(c(br_sub_cids_strict,  br_sub_cids_simple))
    br_prod_all <- unique(c(br_prod_cids_strict, br_prod_cids_simple))
    
    score_forward <- sum(left_compounds  %in% br_sub_all) +
      sum(right_compounds %in% br_prod_all)
    score_reverse <- sum(left_compounds  %in% br_prod_all) +
      sum(right_compounds %in% br_sub_all)
    
    if (score_forward > score_reverse) {
      res <- c("forward","moderate")
    } else if (score_reverse > score_forward) {
      res <- c("reverse","moderate")
    } else {
      res <- c("ambiguous","low")
    }
  }
  
  data.frame(Direction = res[1], Confidence = res[2], stringsAsFactors = FALSE)
}


# Robust wrappers for keggGet with a retry mechanism in case of API failure
safe_kegg_get <- function(entry_id, retries = 3, wait_sec = 5) {
  for (i in seq_len(retries)) {
    result <- tryCatch(keggGet(entry_id), error = function(e) NULL)
    if (!is.null(result) && length(result) > 0 && !is.null(result[[1]])) return(result[[1]])
    Sys.sleep(wait_sec)
  }
  return(NULL)
}  

# Robust wrappers for keggLink with a retry mechanism in case of API failure
safe_kegg_link <- function(target, source, retries = 3, wait_sec = 5) {
  for (i in seq_len(retries)) {
    result <- tryCatch(keggLink(target, source), error = function(e) NULL)
    if (!is.null(result) && length(result) > 0) return(result)
    Sys.sleep(wait_sec)
  }
  return(NULL)
}


# Helper: extract C/G IDs from one side string
.extract_cg_ids <- function(side_str) {
  if (is.na(side_str) || !nzchar(side_str)) return(character())
  unique(str_extract_all(side_str, "(?:C|G)\\d{5}")[[1]])
}

# Helper: detect direction and split equation
.split_equation <- function(eq) {
  if (grepl("\\s<=>\\s", eq)) {
    parts <- strsplit(eq, "\\s<=>\\s", perl = TRUE)[[1]]
    list(dir = "reversible", left = parts[1], right = parts[2])
  } else if (grepl("\\s=>\\s", eq)) {
    parts <- strsplit(eq, "\\s=>\\s", perl = TRUE)[[1]]
    list(dir = "forward", left = parts[1], right = parts[2])
  } else {
    list(dir = "unknown", left = NA_character_, right = NA_character_)
  }
}

# Reads KGML-derived pathway priors from the text file `reaction_mapformula.txt` and returns a data table with reactions, directions, and a list of compounds
# if long = TRUE -> returns a long tidy format with one row per compound and role
load_pathway_prior <- function(file, long = FALSE) {
  # Read as raw lines then parse, to be tolerant to spacing
  raw <- readLines(file, warn = FALSE)
  # Drop empties
  raw <- raw[nzchar(trimws(raw))]
  # Split into three fields by the two colons
  # Safer parse than fread with ":" because equations also contain ":" in names sometimes
  parsed <- t(vapply(strsplit(raw, ":", fixed = TRUE), function(x) {
    # Expect at least 3 fields: Rxxxx, pathway, equation
    c(Reaction_ID = trimws(x[1]),
      Pathway_ID  = trimws(x[2]),
      Equation    = trimws(paste(x[-c(1,2)], collapse = ":")))
  }, FUN.VALUE = c(Reaction_ID = "", Pathway_ID = "", Equation = "")))
  dt <- as.data.table(parsed)
  
  # Normalize IDs
  dt[, Reaction_ID := gsub("^R", "R", Reaction_ID)]  # keep as is
  dt[, Pathway_ID  := gsub("^0*", "", Pathway_ID)]   # strip leading zeros for convenience (optional)
  
  # Split equation and detect direction
  spl <- lapply(dt$Equation, .split_equation)
  dt[, Direction := vapply(spl, `[[`, "", "dir")]
  dt[, Left_Str  := vapply(spl, `[[`, "", "left")]
  dt[, Right_Str := vapply(spl, `[[`, "", "right")]
  
  # Extract C/G IDs into list columns (no sorting by these!)
  dt[, Left_Compounds  := lapply(Left_Str,  .extract_cg_ids)]
  dt[, Right_Compounds := lapply(Right_Str, .extract_cg_ids)]
  
  # You can safely order by scalar columns only
  setorder(dt, Reaction_ID, Pathway_ID, Direction)
  
  if (!long) return(dt)
  
  # Long tidy form: one row per side/compound with stoichiometry sign (+1/-1 for forward)
  # For reversible, we keep Role = both ways at +1/-1 in two rows each.
  long_list <- list()
  for (i in seq_len(nrow(dt))) {
    rid <- dt$Reaction_ID[i]
    pid <- dt$Pathway_ID[i]
    dir <- dt$Direction[i]
    eqn <- dt$Equation[i]
    L   <- dt$Left_Compounds[[i]]
    R   <- dt$Right_Compounds[[i]]
    
    if (length(L)) {
      long_list[[length(long_list)+1]] <- data.table(
        Reaction_ID = rid, Pathway_ID = pid, Direction = dir, Equation = eqn,
        Role = "substrate", Compound = L, Stoich_Sign = -1L
      )
    }
    if (length(R)) {
      long_list[[length(long_list)+1]] <- data.table(
        Reaction_ID = rid, Pathway_ID = pid, Direction = dir, Equation = eqn,
        Role = "product", Compound = R, Stoich_Sign = 1L
      )
    }
    if (identical(dir, "reversible")) {
      # Also add reversed interpretation (optional; comment out if you don’t want it)
      if (length(R)) {
        long_list[[length(long_list)+1]] <- data.table(
          Reaction_ID = rid, Pathway_ID = pid, Direction = "reversible",
          Equation = eqn, Role = "substrate_rev", Compound = R, Stoich_Sign = -1L
        )
      }
      if (length(L)) {
        long_list[[length(long_list)+1]] <- data.table(
          Reaction_ID = rid, Pathway_ID = pid, Direction = "reversible",
          Equation = eqn, Role = "product_rev", Compound = L, Stoich_Sign = 1L
        )
      }
    }
  }
  out <- rbindlist(long_list, use.names = TRUE, fill = TRUE)
  setorder(out, Reaction_ID, Pathway_ID, Role, Compound)
  out
}

# A safe wrapper for QueryBrenda that returns NULL on error or empty result to prevent script interruption
safe_QueryBrenda <- function(brenda_tbl, ec) {
  res <- tryCatch({
    QueryBrenda(brenda_tbl, EC = ec)
  }, error = function(e) {
    message("Error querying BRENDA for EC ", ec, ": ", e$message)
    return(NULL)
  })
  
  # Handle empty results too
  if (is.null(res) || length(res) == 0) {
    message("The EC number ", ec, " is not in the BRENDA DB")
    return(NULL)
  }
  
  return(res[[1]])
}

# helper function for evaluating coefficients in case there are n or n+1 etc
eval_coef <- function(x, n = 1) {
  x <- gsub("\\s+", "", x)  # strip spaces
  vapply(x, function(e) {
    # pure number
    if (grepl("^[+-]?\\d+(?:\\.\\d+)?$", e, perl = TRUE)) return(as.numeric(e))
    # patterns: "n", "2n", "4n+1", "n-2", etc.
    m <- regexec("^(?:(\\d+(?:\\.\\d+)?)?n)([+-]\\d+(?:\\.\\d+)?)?$", e, perl = TRUE)
    mm <- regmatches(e, m)[[1]]
    if (length(mm)) {
      a <- if (length(mm) >= 2 && nzchar(mm[2])) as.numeric(mm[2]) else 1
      b <- if (length(mm) >= 3 && nzchar(mm[3])) as.numeric(mm[3]) else 0
      return(a * n + b)
    }
    NA_real_
  }, numeric(1))
}

# This function takes a set of EC numbers and integrates data from KEGG reactions, 
# enzyme entries, BRENDA database, and optionally pathway priors to determine the role 
# (substrate or product) of compounds in each reaction, along with stoichiometry, 
# direction, confidence, and source of the information.

# ECs - is a vector of unique EC numbers in the sample of interest
# brenda_tbl - to be downloaded from Brenda db or using BrendaDb library
# kegg_compounds_df_exp - a data table with kegg compounds and glycans and synonyms
# kegg_rxn_dt - prepared table of kegg reactions
# pathway_prior_dt -  pathway reaction map formula
# verbose = TRUE if information needed
build_cmpd_ec_role_table <- function(
    ECs, brenda_tbl, kegg_compounds_df_exp, kegg_rxn_dt, pathway_prior_dt, verbose = TRUE
) {
  `%||%` <- function(x, y) {
    if (!is.null(x)) x else y
  }
  unique_ecs <- unique(ECs)
  cmpd_list <- list()
  name_to_cid_lookup <- create_name_to_cid_lookup(kegg_compounds_df_exp)
  
  for (ec in unique_ecs) {
    if (verbose) cat("Processing EC", ec, "\n")
    
    entry <- safe_kegg_get(ec)
    substrates <- entry$SUBSTRATE
    products   <- entry$PRODUCT
    
    ec_rxns <- kegg_rxn_dt[EC == ec]
    
    enzyme_subs  <- if (!is.null(substrates)) unlist(regmatches(substrates, gregexpr("[CG]\\d{5}", substrates))) else character()
    enzyme_prods <- if (!is.null(products))   unlist(regmatches(products,   gregexpr("[CG]\\d{5}", products)))   else character()
    
    has_subs_prods <- length(enzyme_subs) > 0 || length(enzyme_prods) > 0
    has_rxns       <- nrow(ec_rxns) > 0
    
    # Case 1: no reactions, but enzyme entry has substrates/products
    if (has_subs_prods && !has_rxns) {
      if (verbose) cat("  - No reaction IDs; using enzyme substrate/product data directly\n")
      for (s in enzyme_subs) {
        cmpd_list[[length(cmpd_list) + 1]] <- data.table(
          EC = ec, Compound = s, Role = "substrate", Stoichiometry = -1,  SignCoef=-1,
          Confidence = "moderate", Source = "kegg_enzyme_entry",
          Reaction_ID = NA_character_, Equation = entry$REACTION %||% NA_character_
        )
      }
      for (p in enzyme_prods) {
        cmpd_list[[length(cmpd_list) + 1]] <- data.table(
          EC = ec, Compound = p, Role = "product", Stoichiometry = 1,SignCoef=1,
          Confidence = "moderate", Source = "kegg_enzyme_entry",
          Reaction_ID = NA_character_, Equation = entry$REACTION %||% NA_character_
        )
      }
    }
    
    # Case 2: have reactions
    if (has_rxns) {
      if (verbose) cat(" Using enzyme substrate/product data from reaction\n")
      
      entry_brenda <- NULL 
      brenda_is_needed <- FALSE  
      
      for (i in seq_len(nrow(ec_rxns))) {
        row         <- ec_rxns[i]
        left        <- row$Left_Compounds[[1]]
        right       <- row$Right_Compounds[[1]]
        left_coefs  <- row$Left_Coefficients[[1]]
        right_coefs <- row$Right_Coefficients[[1]]
        reaction_id <- row$Reaction_ID
        is_uni      <- row$Is_Unidirectional
        
        direction  <- NULL
        dir_source <- NULL
        confidence <- NA
        
        
        # 2.1: Unidirectional KEGG equation => forward
        if (is_uni) {
          if (verbose) cat("The reaction was unidirectional\n")
          
          direction  <- "forward"
          dir_source <- "kegg_rxn"
          confidence <- "high"
        }
        
        # 2.2: Use enzyme SUBSTRATE/PRODUCT side overlap if still unresolved
        if (is.null(direction) && has_subs_prods) {
          if (verbose) cat("Trying enzyme SUBSTRATE/PRODUCT side overlap to resolve reaction\n")
          # Check for a clear forward direction
          if (sum(left %in% enzyme_subs) > 0 && 
              sum(right %in% enzyme_prods) > 0 && 
              sum(left %in% enzyme_prods) < sum(left %in% enzyme_subs) && 
              sum(right %in% enzyme_subs) < sum(right %in% enzyme_prods)) {
            direction <- "forward"
            dir_source <- "kegg_enzyme & kegg_rxn"
            confidence <- "high"
          } 
          # Check for a clear reverse direction
          if (sum(left %in% enzyme_prods) > 0 && 
              sum(right %in% enzyme_subs) > 0 &&
              sum(left %in% enzyme_subs) < sum(left %in% enzyme_prods) &&
              sum(right %in% enzyme_prods) < sum(right %in% enzyme_subs)) {
            direction <- "reverse"
            dir_source <- "kegg_enzyme & kegg_rxn"
            confidence <- "high"
          }
        }
        
        # 2.3: Try BRENDA if still unresolved and reaction reversible
        if (is.null(direction) && !is_uni) {
          if (verbose) cat("  Trying Brenda to resolve reaction\n")
          
          if (!brenda_is_needed) {
            entry_brenda <- safe_QueryBrenda(brenda_tbl, ec)
            brenda_is_needed <- TRUE
          }
          
          sp_tbl <- tryCatch(entry_brenda$interactions$`substrate.product`, error = function(e) NULL)
          
          if (is.data.frame(sp_tbl) && NROW(sp_tbl) > 0) {
            dir_info <- infer_direction_from_brenda(
              ec = ec,
              left_compounds  = left,
              right_compounds = right,
              sp_tbl = sp_tbl,
              name_to_cid_lookup = name_to_cid_lookup
            )
            if (is.data.frame(dir_info) && NROW(dir_info) > 0) {
              d <- dir_info$Direction[1]
              if (!is.na(d) && d %in% c("forward","reverse")) {
                direction  <- d
                dir_source <- "brenda"
                confidence <- dir_info$Confidence[1]
              }
            }
          }
          
        }
        
        # 2.4: LAST RESORT – use pathway prior if still unresolved
        if ((is.null(direction) || direction=="ambiguous" ) && !is.null(pathway_prior_dt)) {
          if (verbose) cat(" Trying Pathway-level resolution\n")
          pri <- pathway_prior_dt[.(reaction_id)]
          if (nrow(pri) > 0 && any(pri$Direction == "forward", na.rm=TRUE)) {
            direction  <- "forward"
            dir_source <- "kegg_pathway_prior"
            confidence <- "low"
          }
          if (nrow(pri) > 0 && any(pri$Direction == "reverse", na.rm=TRUE)) {
            direction  <- "reverse"
            dir_source <- "kegg_pathway_prior"
            confidence <- "low"
          }
        }
        
        # default
        if (is.null(direction)) { direction <- "ambiguous"; dir_source <- "unknown"; confidence<-"NA" }
        
        # FINAL  Emit roles with stoichiometry 
        if (direction %in% c("forward", "ambiguous")) {
          for (j in seq_along(left)) {
            cmpd_list[[length(cmpd_list)+1]] <- data.table(
              EC = ec, Compound = left[j], Role = "substrate",
              Confidence = confidence, Source = dir_source,
              Reaction_ID = reaction_id, Stoichiometry = left_coefs[j], SignCoef=-1, 
              Equation = row$Equation %||% NA_character_
            )
          }
          for (j in seq_along(right)) {
            cmpd_list[[length(cmpd_list)+1]] <- data.table(
              EC = ec, Compound = right[j], Role = "product",
              Confidence = confidence, Source = dir_source,
              Reaction_ID = reaction_id, Stoichiometry = right_coefs[j], SignCoef=1,
              Equation = row$Equation %||% NA_character_
            )
          }
        }
        if (direction %in% c("reverse", "ambiguous")) {
          for (j in seq_along(right)) {
            cmpd_list[[length(cmpd_list)+1]] <- data.table(
              EC = ec, Compound = right[j], Role = "substrate",
              Confidence = confidence, Source = dir_source,
              Reaction_ID = reaction_id, Stoichiometry = right_coefs[j], SignCoef=-1,
              Equation = row$Equation %||% NA_character_
            )
          }
          for (j in seq_along(left)) {
            cmpd_list[[length(cmpd_list)+1]] <- data.table(
              EC = ec, Compound = left[j], Role = "product",
              Confidence = confidence, Source = dir_source,
              Reaction_ID = reaction_id, Stoichiometry = left_coefs[j], SignCoef=1,
              Equation = row$Equation %||% NA_character_
            )
          }
        }
      }
    }
  }
  
  rbindlist(cmpd_list, fill = TRUE)
}

# HOTFIX for collect(Inf) compatibility
hotfix_collect_inf <- function() {
  if (!requireNamespace("dplyr", quietly = TRUE) ||
      !requireNamespace("dbplyr", quietly = TRUE)) {
    stop("Please install dplyr and dbplyr first.")
  }
  # Replace the dplyr S3 method so unnamed 'Inf' is treated as n = Inf
  fun <- function(x, n = Inf, ...) dbplyr:::collect.tbl_sql(x, n = n, ...)
  registerS3method("collect", "tbl_sql", fun, envir = asNamespace("dplyr"))
  message("Hotfix installed: dplyr::collect.tbl_sql now accepts 'n = Inf'.")
}
