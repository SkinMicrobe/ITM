#!/bin/bash
# Step 1b: Batch-convert .sra files to gzipped FASTQ, with resume and a final
#          check-list of .sra files that produced no output.
# Input : directory containing .sra files (SRA_DIR, searched recursively)
# Output: gzipped FASTQ in FASTQ_DIR; report of unfinished .sra files
# Tools : fasterq-dump (SRA Toolkit), pigz
# Usage : edit the configuration block below, then bash 01-batch.sra2fastq+check.sh

# === User configuration ===
SRA_DIR="/path/to/sra_files"            # directory containing .sra files
FASTQ_DIR="/path/to/fastq_output"       # output directory for FASTQ files
TMP_DIR="/path/to/tmp"                  # scratch directory for fasterq-dump
THREADS=16                              # threads for fasterq-dump and pigz

: "${SRA_DIR:?Set SRA_DIR in the configuration block}"
: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"

mkdir -p "$FASTQ_DIR" "$TMP_DIR"

find "$SRA_DIR" -name "*.sra" | while read -r sra_file; do
    if [[ -f "$sra_file" ]]; then
        filename=$(basename -- "$sra_file")
        filename_noext="${filename%.sra}"
        output_file_prefix="$FASTQ_DIR/${filename_noext}"

        # Skip if outputs already exist
        output_exists=false
        for fastq_file in "${output_file_prefix}"*.fastq.gz; do
            if [[ -f "$fastq_file" ]]; then
                output_exists=true
                break
            fi
        done
        if [ "$output_exists" = true ]; then
            echo "Skipped: $sra_file (output files already exist)"
            continue
        fi

        fasterq-dump "$sra_file" --split-3 -p -e "$THREADS" -O "$FASTQ_DIR" --temp "$TMP_DIR"

        # Compress the FASTQ files produced by --split-3 (1 to 3 files per run)
        for fastq_file in "${output_file_prefix}"*.fastq; do
            if [[ -f "$fastq_file" ]]; then
                pigz -p "$THREADS" "$fastq_file"
            fi
        done

        echo "Processed: $sra_file"
    fi
done

# List .sra files that produced no FASTQ output
echo "The following .sra files produced no output:"
find "$SRA_DIR" -name "*.sra" | while read -r sra_file; do
    filename=$(basename -- "$sra_file")
    filename_noext="${filename%.sra}"
    output_file_prefix="$FASTQ_DIR/${filename_noext}"
    fastq_files_count=$(find "${output_file_prefix}"*.fastq.gz 2>/dev/null | wc -l)
    if [ "$fastq_files_count" -eq 0 ]; then
        echo "$sra_file"
    fi
done
