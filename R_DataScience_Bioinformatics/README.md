# R_DataScience_Bioinformatics

Reproducible R workflow for small-scale gene-expression analysis with validation, transformation, annotation mapping, and publication-style visual outputs.

## Objective
Create a robust script that converts raw expression inputs into interpretable visual summaries with defensiveness against common data-quality issues.

## Repository Files
- `rds_assignment.R` — main end-to-end script
- `RDS report.pdf` — concise interpretation report

## Workflow Overview
1. Validate required input structure and columns
2. Align gene/sample identifiers across files
3. Apply `log2(x + 1)` transformation
4. Map IDs to descriptive annotations
5. Generate:
   - clustered heatmap
   - semi-ordered heatmap
   - treatment-group boxplot with points

## Expected Inputs (local)
- `data_all.csv`
- `gene_annotation.csv`
- `sample_annotation.csv`
- `genelist_15.txt`

## Run
```r
install.packages(c("ggplot2", "dplyr", "readr", "pheatmap"))
source("rds_assignment.R")
```

## Career Relevance
Demonstrates practical R-based analysis skills used in bioinformatics reporting pipelines:
- data validation
- reproducible scripting
- biologically interpretable visualization
