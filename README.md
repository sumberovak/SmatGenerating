# Microbial Metabolic Potential Pipeline

This repository implements a comprehensive bioinformatics workflow in for predicting the metabolic potential of microbial organisms. The pipeline transforms a simple list of bacterial species into a S-matrix, which describes the relationship between microbial taxa and their predicted ability to produce or consume specific metabolites.

## Workflow

```mermaid
flowchart TD
    A[Input: Microbial Species List] --> B[Taxonomic Mapping - NCBI Taxonomy]
    B --> C[Proteome Retrieval - NCBI Datasets]
    C --> D[Functional Annotation - MicrobeAnnotator]
    D --> E[KO Assignment and Filtering]
    E --> F[KEGG Matrix Construction KO by Taxon]
    F --> G[Environmental Metabolome Matrix EMM]
    G --> H[S Matrix Derivation PRMT Framework]
    H --> I[Species-level Metabolic Potential Profiles]
```
```mermaid
flowchart LR

A[Species list] --> B[Taxonomic mapping]
B --> C[Proteome retrieval]
C --> D[Functional annotation]
D --> E[KO assignment]
E --> F[KEGG matrix]
F --> G[Metabolome matrix]
G --> H[S matrix PRMT]
H --> I[Metabolic profiles]
```

## Pipeline description

### 1. Taxonomic Mapping and Data Acquisition
Microbial species names are systematically mapped to **NCBI Taxonomy identifiers**. The module incorporates both local taxonomic resolution and remote validation via the NCBI Taxonomy API. 

### 2. Proteome Data Acquisition
Proteomes are retrieved from the NCBI Datasets resource using an iterative, failure-tolerant downloading strategy.

### 3. Functional Annotation of Proteomes
Recovered proteomes are functionally annotated using **MicrobeAnnotator**, which assigns **KEGG Orthology (KO)** identifiers to predicted protein sequences. 

### 4. Construction of the KEGG Functional Matrix
A binary **KO × Taxon matrix** is generated, representing the presence or absence of KEGG orthologs across microbial taxa. This matrix forms the basis for downstream metabolic inference.

### 5. Environmental Metabolome Matrix (EMM)
The EMM matrix integrates multiple biochemical knowledge bases, including **KEGG reaction networks and BRENDA enzyme data**, to establish relationships between:
- enzymes (EC numbers / KOs)
- biochemical reactions
- metabolites
- reaction directionality and stoichiometry

### 6. Matrix of Bacterial Metabolic Potential (S-matrix)
The final S-matrix is computed as a matrix multiplication between the KEGG functional matrix and the EMM matrix. This operation yields a quantitative estimate of species-specific metabolic transformation potential, consistent with the PRMT framework.

