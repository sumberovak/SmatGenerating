This pipeline was developed by: **Maria Persico, Eva Budinska, Katerina Sumberova**

# Microbial Metabolic Potential Pipeline

This repository implements a comprehensive bioinformatics workflow for predicting the metabolic potential of microbial organisms. The pipeline transforms a simple list of bacterial species into a S-matrix, which describes the relationship between microbial taxa and their predicted ability to produce or consume specific metabolites. Each step of the workflow is accompanied by its own detailed documentation, providing explanations, implementation details, and usage instructions.

## Workflow
0. Taxonomic Classification
1. Taxonomic Mapping - NCBI Taxonomy
2. Proteome Retrieval - NCBI Datasets
3. Functional Annotation - MicrobeAnnotator
4. KEGG Matrix Construction (KO by Taxon)
5. Environmental Metabolome Matrix EMM (Compound by KO)
6. Matrix of Bacterial Metabolic Potential (S-matrix) - PRMT Framework

## Pipeline description

### 0. Taxonomic Classification
Microbial taxa are taxonomically classified at the appropriate taxonomic resolution, using suitable classification tools and reference databases (e.g., MetaPhlAn, StrainPhlAn, AGORA).

### 1. Taxonomic Mapping and Data Acquisition
Microbial species names are systematically mapped to **NCBI Taxonomy identifiers**. The function incorporates both local taxonomic resolution and remote validation via the NCBI Taxonomy API. 

### 2. Proteome Data Acquisition
Proteomes are retrieved from the NCBI Datasets resource using an iterative, failure-tolerant downloading strategy.

### 3. Functional Annotation of Proteomes
Recovered proteomes are functionally annotated using MicrobeAnnotator, which assigns KEGG Orthology (KO) identifiers to downloaded protein sequences. 

### 4. Construction of the KEGG Functional Matrix
A binary **KO × Taxon matrix** is generated, representing the presence or absence of KEGG orthologs across microbial taxa. This matrix forms the basis for the subsequent estimation of metabolic potential.

### 5. Environmental Metabolome Matrix (EMM)
The EMM matrix integrates multiple biochemical knowledge bases, including KEGG reaction networks and BRENDA enzyme data, to establish relationships between:
- enzymes (EC numbers / KOs)
- biochemical reactions
- metabolites
- reaction directionality and stoichiometry

### 6. Matrix of Bacterial Metabolic Potential (S-matrix)
The final S-matrix is computed as a matrix multiplication between the KEGG functional matrix and the EMM matrix. This operation yields a quantitative estimate of species-specific metabolic transformation potential, consistent with the PRMT framework.

