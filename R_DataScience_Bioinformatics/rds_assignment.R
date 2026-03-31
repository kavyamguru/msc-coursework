############################################################
# RDS Assignment: Custom Workflow (Heatmaps + Boxplot)
# Author: B269797
# Purpose:
#   - Load expression, gene annotation, sample annotation, and a gene list
#   - Validate inputs defensively
#   - Log-transform expression
#   - Subset to genelist, rename genes to LongName, add Type
#   - Make two heatmaps (rows+cols clustered; rows-only)
#   - Make a boxplot of expression by treatment group
#
# Inputs (in working directory):
#   data_all.csv            # rows = genes, cols = samples; first column is gene IDs
#   gene_annotation.csv     # columns: X (geneID), LongName, Type
#   sample_annotation.csv   # columns: SampleName, TreatmentGroup
#   genelist_15.txt         # one geneID per line
#
# Output:
#   Heatmaps drawn to the active device; base R boxplot + jitter
############################################################

suppressPackageStartupMessages({
  library(ggplot2)   # (not strictly needed for base plots, but ok to keep)
  library(dplyr)
  library(readr)
  library(pheatmap)
})

## ------------------------------ ##
## 1) Load data
## ------------------------------ ##
# Expression matrix: gene IDs in row 1 (header), first column is gene ID -> use row.names = 1
data_all <- read.csv("data_all.csv", row.names = 1, check.names = FALSE)

# Gene and sample annotations
gene_annotation   <- read.csv("gene_annotation.csv", check.names = FALSE)
sample_annotation <- read.csv("sample_annotation.csv", check.names = FALSE)

# Gene list (unique per student); one gene ID per line
genelist_raw <- readLines("genelist_15.txt")

## ------------------------------ ##
## 2) Defensive checks
## ------------------------------ ##

# Basic NA checks
if (any(is.na(data_all)))          warning("There are missing values in 'data_all'.")
if (any(is.na(gene_annotation)))   warning("There are missing values in 'gene_annotation'.")
if (any(is.na(sample_annotation))) warning("There are missing values in 'sample_annotation'.")
if (any(is.na(genelist_raw)))      warning("There are missing values (blank lines?) in 'genelist_15.txt'.")

# Required columns in annotation files
required_gene_cols   <- c("X", "LongName", "Type")
required_sample_cols <- c("SampleName", "TreatmentGroup")

missing_gene_cols <- setdiff(required_gene_cols, colnames(gene_annotation))
if (length(missing_gene_cols) > 0) {
  stop("Missing columns in gene_annotation: ", paste(missing_gene_cols, collapse = ", "))
}

missing_sample_cols <- setdiff(required_sample_cols, colnames(sample_annotation))
if (length(missing_sample_cols) > 0) {
  stop("Missing columns in sample_annotation: ", paste(missing_sample_cols, collapse = ", "))
}

# Genelist must exist and be non-empty
genelist <- unique(trimws(genelist_raw))
genelist <- genelist[nzchar(genelist)]
if (length(genelist) == 0) stop("The gene list is empty after trimming.")

# All gene IDs in the expression matrix should be known to the gene annotation table
if (!all(rownames(data_all) %in% gene_annotation$X)) {
  unknown_genes <- setdiff(rownames(data_all), gene_annotation$X)
  stop("Some gene IDs in data_all are not present in gene_annotation$X. Examples: ",
       paste(utils::head(unknown_genes, 10), collapse = ", "))
}

# All samples (columns) should be in sample_annotation$SampleName
if (!all(colnames(data_all) %in% sample_annotation$SampleName)) {
  unknown_samples <- setdiff(colnames(data_all), sample_annotation$SampleName)
  stop("Some sample names in data_all are not present in sample_annotation$SampleName. Examples: ",
       paste(utils::head(unknown_samples, 10), collapse = ", "))
}

# Genes in genelist should intersect with data_all rownames
genes_in_data <- intersect(genelist, rownames(data_all))
if (length(genes_in_data) == 0) {
  stop("None of the genes in genelist_15.txt are present in data_all.")
}
if (length(genes_in_data) < length(genelist)) {
  missing_from_data <- setdiff(genelist, genes_in_data)
  warning("Some genes from genelist_15.txt are not found in data_all. Examples: ",
          paste(utils::head(missing_from_data, 10), collapse = ", "))
}

## ------------------------------ ##
## 3) Subset, map long names and types
## ------------------------------ ##
# Filter expression to the genes in data (ensure unique ordering as in genelist where possible)
filtered_data <- data_all[unique(genes_in_data), , drop = FALSE]

# Map LongName and Type using gene_annotation$X as the join key
# Build a lookup for speed/readability
gene_lookup <- gene_annotation |>
  dplyr::select(X, LongName, Type) |>
  dplyr::distinct(X, .keep_all = TRUE)

# Ensure every filtered gene has an annotation row
if (!all(rownames(filtered_data) %in% gene_lookup$X)) {
  missing_annot <- setdiff(rownames(filtered_data), gene_lookup$X)
  stop("Some filtered genes are missing from gene_annotation$X: ",
       paste(missing_annot, collapse = ", "))
}

# Reorder lookup to match filtered_data row order
lookup_matched <- gene_lookup[match(rownames(filtered_data), gene_lookup$X), ]

# Replace rownames with LongName (as required by brief)
rownames(filtered_data) <- lookup_matched$LongName

# Keep a vector of gene types in the same order for row annotations
gene_types <- lookup_matched$Type
names(gene_types) <- rownames(filtered_data)

## ------------------------------ ##
## 4) Numeric-only matrix + log2 transform
## ------------------------------ ##
# Ensure numeric-only; some read.csv may coerce; check.names = FALSE avoids name mangling
numeric_data <- filtered_data[, sapply(filtered_data, is.numeric), drop = FALSE]
if (ncol(numeric_data) == 0) stop("No numeric columns found in filtered_data.")

log_numeric_data <- log2(numeric_data + 1)  # stabilize variance / reduce skew

# Sanity checks on dimensions
if (nrow(log_numeric_data) <= 1 || ncol(log_numeric_data) <= 1) {
  stop("log_numeric_data must have at least 2 rows and 2 columns for clustering/plotting.")
}

## ------------------------------ ##
## 5) Build sample annotations and align columns
## ------------------------------ ##
# All column names must be in sample_annotation
if (!all(colnames(log_numeric_data) %in% sample_annotation$SampleName)) {
  stop("Column names in log_numeric_data do not all exist in sample_annotation$SampleName.")
}

# Build TreatmentGroup vector in column order
sample_groups <- sample_annotation$TreatmentGroup[
  match(colnames(log_numeric_data), sample_annotation$SampleName)
]

if (any(is.na(sample_groups)) || any(sample_groups == "")) {
  stop("Invalid (NA/empty) entries found while mapping sample_groups from sample_annotation.")
}

# Row annotation (gene Type) as a data.frame for pheatmap
row_annot <- data.frame(Type = gene_types[rownames(log_numeric_data)], row.names = rownames(log_numeric_data))

# Column annotation (TreatmentGroup) as a data.frame for pheatmap
col_annot <- data.frame(TreatmentGroup = sample_groups, row.names = colnames(log_numeric_data))

## ------------------------------ ##
## 6) Heatmaps
## ------------------------------ ##
# Heatmap 1: cluster rows (genes) and columns (samples)
pheatmap(
  mat            = log_numeric_data,
  cluster_rows   = TRUE,
  cluster_cols   = TRUE,
  annotation_row = row_annot,
  annotation_col = col_annot,
  fontsize_row   = 8,
  fontsize_col   = 11,
  main           = "Heatmap: Genes and Samples Clustered"
)

# Heatmap 2: cluster rows (genes) only
pheatmap(
  mat            = log_numeric_data,
  cluster_rows   = TRUE,
  cluster_cols   = FALSE,
  annotation_row = row_annot,
  annotation_col = col_annot,
  fontsize_row   = 8,
  fontsize_col   = 11,
  main           = "Heatmap: Genes Clustered Only"
)

## ------------------------------ ##
## 7) Boxplot of expression by TreatmentGroup
## ------------------------------ ##
# Convert matrix to long format for base boxplot + stripchart.
# For base R, we’ll build a data.frame(value, names) where
#  - value = vector of all intensities
#  - names = treatment group per column replicated for each gene
value_vec <- as.vector(as.matrix(log_numeric_data))
names_vec <- rep(sample_groups, each = nrow(log_numeric_data))

boxplot_data <- data.frame(
  value = value_vec,
  names = names_vec,
  stringsAsFactors = FALSE
)

# Final validation of boxplot data
if (!is.numeric(boxplot_data$value)) {
  stop("'value' in boxplot_data must be numeric.")
}
if (any(is.na(boxplot_data$names)) || any(!nzchar(boxplot_data$names))) {
  stop("'names' in boxplot_data contains NA or empty strings.")
}
if (nrow(boxplot_data) != length(sample_groups) * nrow(log_numeric_data)) {
  stop("boxplot_data row count mismatch; check vectorization step.")
}

# Base R boxplot (as per assignment’s example)
boxplot(
  value ~ names,
  data = boxplot_data,
  col  = "grey",
  xlab = "Treatment Group",
  ylab = "Expression (log2 + 1)"
)

# Overlay jittered points
stripchart(
  value ~ names,
  data     = boxplot_data,
  method   = "jitter",
  pch      = 19,
  col      = 2:5,
  vertical = TRUE,
  add      = TRUE
)

############################################################
# End of script
# Tip: In your R Markdown, source() this script or inline the
#      chunks to knit a final report with figures.
############################################################

