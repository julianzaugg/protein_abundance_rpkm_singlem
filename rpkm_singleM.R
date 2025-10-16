# TEMPLATE FOR CALCULATING RPKM VALUES FOR GENE DATABASE

# The BiocManager amd pacman packages are R package management tools. 
# They make it more straightforward to install certain packages
if (!require("BiocManager", quietly = TRUE))
  install.packages("BiocManager")
if(!require("pacman"))
  install.packages("pacman")

# Use the p_load function from the pacman package to check if packages are installed. 
# If not they are not installed, the function will download and and install them for you
pacman::p_load("tidyverse", "reshape2", "openxlsx", "data.table")

# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# Utility functions

#' Convert a dataframe to a matrix. First column becomes row names
#' @param mydataframe input dataframe
df2m <- function(mydataframe){
  mymatrix <- mydataframe
  rownames(mymatrix) <- mydataframe[,1]
  mymatrix[,1] <- NULL
  mymatrix <- as.matrix(mymatrix)
  mymatrix
}

#' Convert a matrix to a dataframe. Rows become first column.
#' @param column_name Name of the new column (defaults to "Row_variable")
m2df <- function(mymatrix, column_name = "Row_variable"){
  mydf <- as.data.frame(mymatrix)
  cur_names <- names(mydf)
  mydf[, column_name] <- rownames(mydf)
  rownames(mydf) <- NULL
  mydf <- mydf[,c(column_name,cur_names)]
  return(mydf)
}

# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
THREADS=1

options <- commandArgs(trailingOnly = TRUE)

# Directory containing format 6, TSV, BLAST results, 
# generated from BLASTing DIAMOND databases packaged in SingleM marker gene (meta)package.
# "sample" (sample ID) column MUST have been inserted as first column.
# Assume each file is of format GENE_NAME_blast.tsv. GENE_NAME must match other input files.
# e.g. "S3.1.ribosomal_protein_L2_rplB_blast.tsv"
# Example:
# sample  qseqid  sseqid  stitle  pident  length  mismatch  gapopen qstart  qend  sstart  send  evalue  bitscore  qlen  slen  percent_query_aligned percent_subject_aligned
# RA3377_J4990_S1 A00632:249:H7FJJDSX5:1:1107:23972:18865 EIF_2_alpha~RS_GCF_000016525.1  EIF_2_alpha~RS_GCF_000016525.1  100 49  0 0 148 2 156 204 1.69e-29  100 150 266 0.973 0.180
singlem_blast_dir <- options[1]

# TSV file containing a "Gene"  and "avg_len" column. "Gene" must match GENE_NAME in SingleM BLAST results filename. sseqid is not used
# 
# Gene    num_seqs        sum_len min_len avg_len max_len
# S3.10.ribosomal_protein_S19_rpsS        42,564  3,394,932       30      79.8    80
singlem_marker_average_lengths_file <- options[2]

# ------------------------------------------------------------------
# Tab-delimited results from BLASTing database of genes you wish to calculate RPKM for.
# Assumes the following columns: sample (sample ID), qseqid (read ID), sseqid (gene id)
# Example:
# sample  qseqid  sseqid  stitle  pident  length  mismatch  gapopen qstart  qend  sstart  send  evalue  bitscore  qlen  slen  percent_query_aligned percent_subject_aligned
# RA3377_J4990_S1 A00632:249:H7FJJDSX5:1:1101:27236:1407  gnl|TC-DB|Q08636|3.A.2.2.2  gnl|TC-DB|Q08636|3.A.2.2.2 V-type sodium ATPase catalytic subunit A OS=Enterococcus hirae GN=ntpA PE=1 SV=1 78.0  50  11  0 2 151 214 263 4.03e-26  97.4  151 593 0.987 0.083
gene_blast_results.df <- data.table::fread(file = options[3], header = T, nThread = THREADS, sep = "\t")

# Clean up sample names
gene_blast_results.df$sample <- gsub("_.*", "", gene_blast_results.df$sample)

# Output filename prefix will be the name of the input file
output_prefix <- basename(tools::file_path_sans_ext(options[3]))
# ------------------------------------------------------------------

# Location to write results
out_dir <- options[4]
if (is.na(out_dir)){
  out_dir <- normalizePath(".")
}

if (!file.exists(out_dir)){
  stop("Invalid output directory.")
}
out_dir <- normalizePath(out_dir)


# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# Calculate RPKM values for SingleM marker genes

# Load SingleM marker gene BLAST results 
singlem_blast_outputs.v <- list.files(singlem_blast_dir,pattern = ".*_blast.tsv",full.names = T)

# Load the mean gene lengths file
mean_marker_gene_lengths.df <- read.delim(singlem_marker_average_lengths_file, sep = "\t", header = T)
mean_marker_gene_lengths.df$avg_len <- round(mean_marker_gene_lengths.df$avg_len)

# Combine results into single dataframe
singlem_blast_results.df <- data.frame()
for (filename in singlem_blast_outputs.v){
  marker_gene <- gsub("_blast.tsv", "", basename(filename))
  # blast_result.df <- read.table(filename, sep = "\t", header = T)
  blast_result.df <- data.table::fread(file = filename, header = T, nThread = THREADS, sep = "\t")
  blast_result.df$Marker_gene <- marker_gene

  # Clean up sample names
  blast_result.df$sample <- gsub("_.*", "", blast_result.df$sample)

  blast_result.df <- 
    blast_result.df %>% 
    dplyr::relocate(Marker_gene)
  singlem_blast_results.df <- rbind(singlem_blast_results.df, blast_result.df)
}

# Calculate total number of reads mapping for each sample
singlem_mapped_reads.df <-
  singlem_blast_results.df %>%
  dplyr::group_by(sample) %>%
  dplyr::summarise(total_mapped_reads = n()) %>%
  as.data.frame()


# Calculate total number of reads mapping for each sample to each each marker gene
singlem_mapped_reads_per_marker.df <-
  singlem_blast_results.df %>%
  dplyr::group_by(sample,Marker_gene) %>%
  dplyr::summarise(total_mapped_reads = n()) %>%
  as.data.frame()

# Calculate SingleM RPKM for each marker gene
singlem_rpkm.df <- 
  singlem_blast_results.df %>%
  dplyr::group_by(Marker_gene, sample) %>%
  dplyr::summarise(read_count = n()) %>%
  left_join(., singlem_mapped_reads.df[,c("sample", "total_mapped_reads")], by = c("sample" = "sample")) %>%
  left_join(., mean_marker_gene_lengths.df[,c("Gene", "avg_len")], by = c("Marker_gene" = "Gene")) %>%
  dplyr::mutate(rpkm = read_count/((avg_len*3/1000) * total_mapped_reads/1000000)) %>%
  dplyr::select(sample, Marker_gene, rpkm) %>%
  as.data.frame()


# Calculate mean rpkm value per sample, across all marker genes.
# NOTE - One could calculate average per gene, then average over the average values?
singlem_rpkm_means.df <-
  singlem_rpkm.df %>%
  dplyr::mutate(rpkm = ifelse(is.na(rpkm), 0, rpkm)) %>%
  dplyr::group_by(sample) %>%
  dplyr::summarise(Mean_rpkm = mean(rpkm)) %>%
  as.data.frame()

out_path <- file.path(out_dir, paste0(output_prefix, "__singlem_sample_rpkm.xlsx"),fsep = "/")
openxlsx::write.xlsx(list("SingleM_rpkm" = as.data.frame(singlem_rpkm.df),
                          "SingleM_rpkm_means" = singlem_rpkm_means.df), file = out_path)
# openxlsx::write.xlsx(list("SingleM_rpkm" = as.data.frame(singlem_rpkm.df),
#                           "SingleM_rpkm_means" = singlem_rpkm_means.df), file = paste0(out_dir, "/singlem_sample_rpkm.xlsx"))

write.table(x = singlem_rpkm.df, 
  file = file.path(out_dir, paste0(output_prefix, "__singlem_sample_rpkm.tsv"),fsep = "/"), 
  sep = "\t", quote = F, row.names = F)

write.table(x = singlem_rpkm_means.df, 
  file = file.path(out_dir, paste0(output_prefix, "__singlem_rpkm_means.tsv"),fsep = "/"),
  sep = "\t", quote = F, row.names = F)

# write.table(x = singlem_rpkm.df, file = paste0(out_dir, "/,singlem_sample_rpkm.tsv"), sep = "\t", quote = F, row.names = F)
# write.table(x = singlem_rpkm_means.df, file = paste0(out_dir, "/singlem_rpkm_means.tsv"), sep = "\t", quote = F, row.names = F)

# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# Load pre-calculated RPKM values for singleM (see main script)
# singlem_rpkm.df <- read.xlsx("Result_tables/singlem_sample_rpkm.xlsx", sheet = "SingleM_rpkm")
# singlem_rpkm_means.df <- read.xlsx("Result_tables/singlem_sample_rpkm.xlsx", sheet = "SingleM_rpkm_means")

# Calculate the total number of reads that mapped to the reference database 
# for each sample
mapped_reads.df <-
  gene_blast_results.df %>%
  dplyr::group_by(sample) %>%
  dplyr::summarise(total_mapped_reads = n()) %>%
  as.data.frame()

# Calculate the total number of reads that mapped to each sample + 
# ID__Accession, Gene_name, Label, Compound, Compound_clean, Class_clean
mapped_reads_per_gene.df <-
  gene_blast_results.df %>%
  group_by(sample,sseqid) %>%
  dplyr::summarise(total_mapped_reads = n()) %>%
  as.data.frame()

# Calculate the RPKM value per gene
rpkm_per_gene.df <- 
  gene_blast_results.df %>%
  dplyr::group_by(sample, sseqid, slen) %>%
  dplyr::summarise(read_count = n()) %>%
  left_join(., mapped_reads.df[,c("sample", "total_mapped_reads")], by = c("sample" = "sample")) %>%
  dplyr::mutate(rpkm = read_count/((slen*3/1000) * total_mapped_reads/1000000)) %>%
  dplyr::select(sample, sseqid, rpkm) %>%
  pivot_wider(names_from = sample, values_from = rpkm, values_fill = 0) %>%
  as.data.frame()


# Divide by average RPKM for single copy genes
normalise_rpkm_values <- function(rpkm.df, singlem_rpkm_means.df){
  rpkm.m <- df2m(rpkm.df)
  rpkm_normalised.m <- 
    sweep(rpkm.m,2,
          df2m(singlem_rpkm_means.df)[colnames(rpkm.m),],
          FUN = "/")* 100
  rpkm_normalised.m
}

rpkm_per_gene_normalised.m <- normalise_rpkm_values(rpkm_per_gene.df, singlem_rpkm_means.df)

# Convert to dataframe
rpkm_per_gene_normalised.df <- m2df(rpkm_per_gene_normalised.m, "Gene_ID")

# Write to file
write.xlsx(rpkm_per_gene_normalised.df, file.path(out_dir, paste0(output_prefix, "__rpkm_per_gene_normalised.xlsx"),fsep = "/"))
write.table(x = rpkm_per_gene_normalised.df, 
  file = file.path(out_dir, paste0(output_prefix, "__rpkm_per_gene_normalised.tsv"),fsep = "/"),
  sep = "\t", quote = F, row.names = F)

# write.xlsx(rpkm_per_gene_normalised.df, paste0(out_dir, "/rpkm_per_gene_normalised.xlsx"))
# write.table(x = rpkm_per_gene_normalised.df, file = paste0(out_dir, "/rpkm_per_gene_normalised.tsv"), sep = "\t", quote = F, row.names = F)

# Write the number of reads mapping to each gene
mapped_reads_per_gene.df <- 
  mapped_reads_per_gene.df %>%
  tidyr::pivot_wider(id_cols = sseqid, names_from = sample, values_from = total_mapped_reads, values_fill = 0) %>% 
  dplyr::rename(Gene_ID = sseqid) %>%
  as.data.frame()
write.xlsx(mapped_reads_per_gene.df, file.path(out_dir, paste0(output_prefix, "__mapped_reads_per_gene.xlsx"),fsep = "/"))
write.table(x = mapped_reads_per_gene.df, 
  file = file.path(out_dir, paste0(output_prefix, "__mapped_reads_per_gene.tsv"),fsep = "/"),
  sep = "\t", quote = F, row.names = F)


