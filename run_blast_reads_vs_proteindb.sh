module load miniconda3

DATABASE_DIAMOND="my_protein_db.dmnd"
READ_DIR="my/read/dir"
OUTPUT_DIR="my/blast/dir/to_protein_db"

THREADS=10
PTHREADS=5
SEQKIT_THREADS=50
PREFIX="my_protein_db"

# First filter reads to desired length
conda activate seqkit_2.1.0
#conda --stack pigz_2.0.6

mkdir -p $OUTPUT_DIR/filtered_reads

for i in $READ_DIR/*.qc.1.fq.gz; do # assume quality controlled reads
if [[ ! -f $READ_DIR/length_filtered/140bp/$(basename $i) ]]; then
seqkit seq --min-len 140 $i --threads $SEQKIT_THREADS --out-file $READ_DIR/length_filtered/140bp/$(basename $i)
fi
done


conda activate diamond_2.0.14 # parallel installed in environment


run_diamond(){
# $[1] Query
# $[2] Output directory

NAME=$(basename $1)
NAME=${NAME%%.*}

mkdir -p $2
#--query-cover
if [[ ! -f $2/${NAME}_blast.tsv ]]; then

diamond blastx --query $1 \
               --db $DATABASE_DIAMOND \
               --evalue  0.00001 \
               --min-score 40 \
               --query-cover 80 \
               --id 70 \
               --threads $THREADS \
               --outfmt 6 qseqid sseqid stitle pident length mismatch gapopen qstart qend sstart send evalue bitscore qlen slen \
               --max-hsps 1 \
               --max-target-seqs 1 \
               --out $2/${NAME}_1temp

sed -i "s|^|$NAME\t|g" $2/${NAME}_1temp
awk -v OFS='\t' -F "\t" 'function abs(v) {return v < 0 ? -v : v} {$17 = ($15 != 0) ? sprintf("%.3f", abs(($10-$9)) / $15) : "NA"}1' $2/${NAME}_1temp > $2/${NAME}_2temp
awk -v OFS='\t' -F "\t" 'function abs(v) {return v < 0 ? -v : v} {$18 = ($16 != 0) ? sprintf("%.3f", abs(($12-$11)) / $16) : "NA"}1' $2/${NAME}_2temp > $2/${NAME}_blast.tsv

rm $2/${NAME}*temp
fi

}

export -f run_diamond
export DATABASE_DIAMOND
export THREADS


ls $READ_DIR/length_filtered/140bp/*.qc.1.fq.gz | parallel -j $PTHREADS run_diamond {} $OUTPUT_DIR/out

echo -e "sample\tqseqid\tsseqid\tstitle\tpident\tlength\tmismatch\tgapopen\tqstart\tqend\tsstart\tsend\tevalue\tbitscore\tqlen\tslen\tpercent_query_aligned\tpercent_subject_aligned" > $OUTPUT_DIR/${PREFIX}blast.tsv
cat $OUTPUT_DIR/out/*_blast.tsv >> $OUTPUT_DIR/${PREFIX}blast.tsv
