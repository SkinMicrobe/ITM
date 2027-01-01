#!/bin/bash
# Step 4b: Second, deeper host removal against the CHM13 v2.0 (T2T) human
#          reference in sensitive end-to-end mode (stringent alignment presets).
# Input : FASTQ_DIR with paired <sample>_host_remove_R1/_R2.fastq.gz files
#         (i.e. outputs of Step 3)
# Output: OUT_DIR/<sample>_chm_remove_R1/_R2.fastq.gz
# Tools : bowtie2 (v2.5.2); requires a CHM13 v2.0 bowtie2 index
# Usage : edit the configuration block below, then bash 04-bowtie2-2_pe_chm_sen.sh

# === User configuration ===
FASTQ_DIR="/path/to/first_host_removed" # directory with <sample>_host_remove_R1/_R2.fastq.gz
OUT_DIR="/path/to/second_host_removed"  # output directory
BT2_INDEX="/path/to/CHM13v2/bt2_index_prefix"      # bowtie2 index prefix
THREADS=16                              # threads per bowtie2 run

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${OUT_DIR:?Set OUT_DIR in the configuration block}"
: "${BT2_INDEX:?Set BT2_INDEX in the configuration block}"

mkdir -p "$OUT_DIR"

for file in "$FASTQ_DIR"/*_R1.fastq.gz; do
    [ -e "$file" ] || continue
    filename=$(basename "$file")
    file_prefix="${filename%%_*}"

    output="${file_prefix}_chm_remove"
    output_R1="${output}_R1.fastq.gz"
    output_R2="${output}_R2.fastq.gz"

    if [[ -e "$OUT_DIR/$output_R1" ]] && [[ -e "$OUT_DIR/$output_R2" ]]; then
        echo "Skip $output_R1 and $output_R2: they already exist."
        continue
    fi

    input_R2="$FASTQ_DIR/${file_prefix}_host_remove_R2.fastq.gz"

    echo "Running bowtie2 for $file and $input_R2..."
    bowtie2 -p "$THREADS" --quiet -x "$BT2_INDEX" \
        -1 "$file" -2 "$input_R2" \
        --un-conc-gz "$OUT_DIR/$output" --no-unal \
        --end-to-end --very-sensitive -k 16 --np 1 --mp 1,1 \
        --rdg 0,1 --rfg 0,1 --score-min L,0,-0.05 > /dev/null 2>&1

    if [[ -e "$OUT_DIR/${output}.1" ]] && [[ -e "$OUT_DIR/${output}.2" ]]; then
        mv "$OUT_DIR/${output}.1" "$OUT_DIR/$output_R1"
        mv "$OUT_DIR/${output}.2" "$OUT_DIR/$output_R2"
        echo "Processed and moved files for $file_prefix"
    else
        echo "Error: bowtie2 did not generate expected output files for $file_prefix"
    fi
done

wait
