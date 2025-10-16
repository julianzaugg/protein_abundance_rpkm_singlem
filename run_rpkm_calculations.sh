module load miniconda3

# R environment with: BiocManager, pacman, tidyverse, reshape2, openxlsx and data.table
source activate general_R


# Directory containing format 6, TSV, BLAST results, 
# generated from BLASTing DIAMOND databases packaged in SingleM marker gene (meta)package.
# "sample" (sample ID) column should have been inserted as first column.
# Assume each file is of format GENE_NAME_blast.tsv. GENE_NAME must match other input files.
# e.g. "S3.1.ribosomal_protein_L2_rplB_blast.tsv"
# and content should be:
# sample  qseqid  sseqid  stitle  pident  length  mismatch  gapopen qstart  qend  sstart  send  evalue  bitscore  qlen  slen  percent_query_aligned percent_subject_aligned
# RA3377_J4990_S1 A00632:249:H7FJJDSX5:1:1107:23972:18865 EIF_2_alpha~RS_GCF_000016525.1  EIF_2_alpha~RS_GCF_000016525.1  100 49  0 0 148 2 156 204 1.69e-29  100 150 266 0.973 0.180
#
# singlem_blast_dir <- options[1]


# TSV file containing a "Gene"  and "avg_len" column. "Gene" must match GENE_NAME in SingleM BLAST results filename. sseqid is not used
# 
# Gene    num_seqs        sum_len min_len avg_len max_len
# S3.10.ribosomal_protein_S19_rpsS        42,564  3,394,932       30      79.8    80
#
# singlem_marker_average_lengths_file <- options[2]

# Results from BLASTing database of genes you wish to calculate RPKM for.
# Assumes the following columns: sample (sample ID), qseqid (read ID), sseqid (gene id)
# sample  qseqid  sseqid  stitle  pident  length  mismatch  gapopen qstart  qend  sstart  send  evalue  bitscore  qlen  slen  percent_query_aligned percent_subject_aligned
# my_sample A00632:249:H7FJJDSX5:1:1101:27236:1407  gnl|TC-DB|Q08636|3.A.2.2.2  gnl|TC-DB|Q08636|3.A.2.2.2 V-type sodium ATPase catalytic subunit A OS=Enterococcus hirae GN=ntpA PE=1 SV=1 78.0  50  11  0 2 151 214 263 4.03e-26  97.4  151 593 0.987 0.083
#
# gene_blast_results.df <- options[3]

# Location to write results
# out_dir <- options[4]

# CDHIT proteins
conda activate --stack parallel_20211022


BLAST_RESULTS_OUT="my/blast/dir/to_protein_db"
OUT_DIR=my/rpkm/dir/protein_db

MARKER_GENE_LENGTHS=singlem_marker_stats/S5.4.0.GTDB_r226.metapackage_20250331_marker_stats.tsv

# Link singleM blast results
mkdir -p $OUT_DIR/singlem_marker_blast_results
SINGLEM_BLAST_DIR=$OUT_DIR/singlem_marker_blast_results

ln -s "my/blast/dir/to_singlem_markers_R226"/*/*.tsv $SINGLEM_BLAST_DIR/

# Need to loop over individual BLAST results and then combine. Large file size is an issue!
# Will need to copy each BLAST file, add the following header and then process. Once done, remove the created BLAST result (alternatively, edit the header in the code)

rpkm_no_header(){

SAMPLE_NAME=$(basename $1 _blast.tsv)
echo $SAMPLE_NAME

mkdir -p $2/temp

if [[ ! -f $2/${SAMPLE_NAME}__rpkm_per_gene_normalised.tsv ]]; then

echo -e "sample\tqseqid\tsseqid\tstitle\tpident\tlength\tmismatch\tgapopen\tqstart\tqend\tsstart\tsend\tevalue\tbitscore\tqlen\tslen\tpercent_query_aligned\tpercent_subject_aligned" > $2/temp/${SAMPLE_NAME}.tsv
cat $1 >> $2/temp/${SAMPLE_NAME}.tsv

GENE_BLAST_RESULTS=$2/temp/${SAMPLE_NAME}.tsv
Rscript rpkm_singleM.R $SINGLEM_BLAST_DIR $MARKER_GENE_LENGTHS $GENE_BLAST_RESULTS $2

rm $2/temp/${SAMPLE_NAME}.tsv

fi
#done
}
export -f rpkm_no_header
export SINGLEM_BLAST_DIR
export MARKER_GENE_LENGTHS

PTHREADS=30
parallel -j $PTHREADS rpkm_no_header {} $OUT_DIR ::: $BLAST_RESULTS_OUT/*_blast.tsv
