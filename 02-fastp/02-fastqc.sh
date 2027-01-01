#!/bin/bash
# Step 2b: Run FastQC on all gzipped FASTQ files in a directory tree.
# Input : FASTQ_DIR containing *.fastq.gz (searched recursively)
# Output: OUT_DIR FastQC reports
# Tools : fastqc
# Usage : edit the configuration block below, then bash 02-fastqc.sh

# === User configuration ===
FASTQ_DIR="/path/to/fastq"              # directory with *.fastq.gz files
OUT_DIR="/path/to/fastqc_output"        # output directory for FastQC reports

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${OUT_DIR:?Set OUT_DIR in the configuration block}"

mkdir -p "$OUT_DIR"

find "$FASTQ_DIR" -type f -name "*.fastq.gz" | while read fastq_file; do
    fastqc "$fastq_file" -o "$OUT_DIR"
    echo "Processed: $fastq_file"
done
