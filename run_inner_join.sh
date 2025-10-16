module load miniconda3
source activate general_R


Rscript inner_join.R \
my/rpkm/dir/protein_db \
my/rpkm/dir/protein_db/FINAL_mapped_reads_per_gene.tsv \
mapped_reads_per_gene.tsv

Rscript inner_join.R \
my/rpkm/dir/protein_db \
my/rpkm/dir/protein_db/FINAL_rpkm_per_gene_normalised.tsv \
rpkm_per_gene_normalised.tsv
