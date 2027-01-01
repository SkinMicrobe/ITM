#!/bin/bash
# Step 3d: First host removal against GRCh38 (default bowtie2 mode),
#          for TCGA file names carrying the full GDC suffix.
# Input : FASTQ_DIR with paired *.rna_seq.genomic.gdc_realn_fastp_R1/_R2.fastq.gz
# Output: OUT_DIR/<sample>_host_remove_R1/_R2.fastq.gz
# Tools : bowtie2 (v2.5.2); requires a GRCh38.p14 bowtie2 index
# Usage : edit the configuration block below, then bash 03-bowtie2-peTCGA.sh

# === User configuration ===
FASTQ_DIR="/path/to/fastp_output"       # directory with TCGA paired FASTQ files
OUT_DIR="/path/to/host_removed"         # output directory
BT2_INDEX="/path/to/GRCh38.p14/bt2_index_prefix"   # bowtie2 index prefix
THREADS=16                              # threads per bowtie2 run
BATCH=1                                 # samples processed before waiting

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${OUT_DIR:?Set OUT_DIR in the configuration block}"
: "${BT2_INDEX:?Set BT2_INDEX in the configuration block}"

mkdir -p "$OUT_DIR"
count=0

for file in "$FASTQ_DIR"/*.rna_seq.genomic.gdc_realn_fastp_R1.fastq.gz; do
    [ -e "$file" ] || continue
    filename=$(basename "$file")
    file_prefix="${filename%%.*}"

    output="${file_prefix}_host_remove"
    output_R1="${output}_R1.fastq.gz"
    output_R2="${output}_R2.fastq.gz"

    if [[ -e "$OUT_DIR/$output_R1" ]] && [[ -e "$OUT_DIR/$output_R2" ]]; then
        echo "Skip $output_R1 and $output_R2: they already exist."
        continue
    fi

    input_R2="$FASTQ_DIR/${file_prefix}.rna_seq.genomic.gdc_realn_fastp_R2.fastq.gz"

    bowtie2 -p "$THREADS" --quiet -x "$BT2_INDEX" \
        -1 "$file" -2 "$input_R2" \
        --un-conc-gz "$OUT_DIR/$output" --no-unal &

    ((count++))
    if [ "$count" -eq "$BATCH" ]; then
        wait
        count=0
    fi
done

# Rename bowtie2 paired outputs to final R1/R2 names
for file in "$FASTQ_DIR"/*.rna_seq.genomic.gdc_realn_fastp_R1.fastq.gz; do
    [ -e "$file" ] || continue
    filename=$(basename "$file")
    file_prefix="${filename%%.*}"
    output="${file_prefix}_host_remove"
    if [[ -e "$OUT_DIR/${output}.1" && ! -e "$OUT_DIR/${output}_R1.fastq.gz" ]]; then
        mv "$OUT_DIR/${output}.1" "$OUT_DIR/${output}_R1.fastq.gz"
        mv "$OUT_DIR/${output}.2" "$OUT_DIR/${output}_R2.fastq.gz"
    fi
done

wait
