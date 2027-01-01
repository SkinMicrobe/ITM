#!/bin/bash
# Step 1a: Convert coordinate-sorted BAM files to paired FASTQ.
# Input : directory of *.bam files (BAM_DIR)
# Output: ${BAM_DIR} derived FASTQ files <sample>_R1/R2.fastq.gz (OUT_DIR)
# Tools : samtools (sort -n, fastq)
# Usage : edit the configuration block below, then bash 01-bam2fastq.check.sh

# === User configuration ===
BAM_DIR="/path/to/bam_files"            # directory containing .bam files
OUT_DIR="/path/to/fastq_output"         # output directory for FASTQ files
THREADS_SORT=8                          # threads for samtools sort
THREADS_FASTQ=8                         # threads for samtools fastq
MAX_JOBS=4                              # samples processed simultaneously

: "${BAM_DIR:?Set BAM_DIR in the configuration block}"
: "${OUT_DIR:?Set OUT_DIR in the configuration block}"

mkdir -p "$OUT_DIR"

count=0

for bam_file in "$BAM_DIR"/*.bam; do
  [ -e "$bam_file" ] || continue
  filename=$(basename -- "$bam_file")
  base_name="${filename%.bam}"

  fastq_r1="$OUT_DIR/${base_name}_R1.fastq.gz"
  fastq_r2="$OUT_DIR/${base_name}_R2.fastq.gz"

  # Skip samples whose outputs already exist
  if [[ -f "$fastq_r1" && -f "$fastq_r2" ]]; then
    echo "Output files for $filename already exist, skipping conversion."
    continue
  fi

  # Name-sort the BAM, then pipe directly into samtools fastq
  (
    samtools sort -n -@ "$THREADS_SORT" "$bam_file" -o /dev/stdout | \
    samtools fastq -@ "$THREADS_FASTQ" - \
      -1 "$fastq_r1" \
      -2 "$fastq_r2" \
      -0 /dev/null -s /dev/null -n
  ) &

  ((count++))
  if ((count >= MAX_JOBS)); then
    wait
    count=0
  fi
done

wait
echo "Conversion completed."
