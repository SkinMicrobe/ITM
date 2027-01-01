#!/bin/bash
# Step 1c: Concatenate segmented FASTQ files into per-sample merged files.
# Input : SOURCE_DIR with segmented *_1/_2.fastq.gz files and a tab-separated
#         MATCH_FILE mapping: <SAMPLE_NAME> <FASTQ_FILE>
# Output: TARGET_DIR/<SAMPLE_NAME>_merged_1.fastq.gz and _merged_2.fastq.gz
# Usage : edit the configuration block below, then bash 01-cat_pe_gz.sh

# === User configuration ===
SOURCE_DIR="/path/to/segmented_fastq"
TARGET_DIR="/path/to/merged_fastq"
MATCH_FILE="/path/to/sample_file_map.tsv"   # columns: SAMPLE_NAME <tab> FASTQ_FILE

: "${SOURCE_DIR:?Set SOURCE_DIR in the configuration block}"
: "${TARGET_DIR:?Set TARGET_DIR in the configuration block}"
: "${MATCH_FILE:?Set MATCH_FILE in the configuration block}"

mkdir -p "$TARGET_DIR"

declare -A FD_MAP

while IFS=$'\t' read -r SAMPLE_NAME FASTQ_FILE; do
    # Route each file to the R1 or R2 merged output by its suffix
    if [[ $FASTQ_FILE =~ _1.fastq.gz ]]; then
        TARGET_FASTQ="$TARGET_DIR/${SAMPLE_NAME}_merged_1.fastq.gz"
    elif [[ $FASTQ_FILE =~ _2.fastq.gz ]]; then
        TARGET_FASTQ="$TARGET_DIR/${SAMPLE_NAME}_merged_2.fastq.gz"
    else
        echo "Warning: file name does not match the expected pattern: $FASTQ_FILE"
        continue
    fi

    # Open one file descriptor per target file, append each segment to it
    if [ -z "${FD_MAP[$TARGET_FASTQ]:-}" ]; then
        exec {FD}>"$TARGET_FASTQ"
        FD_MAP["$TARGET_FASTQ"]=$FD
    else
        FD=${FD_MAP[$TARGET_FASTQ]}
    fi
    cat "$SOURCE_DIR/$FASTQ_FILE" >&$FD
done < "$MATCH_FILE"

# Close all opened file descriptors
for FD in "${FD_MAP[@]:-}"; do
    exec {FD}>&-
done

echo "All files processed."
