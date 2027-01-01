#!/bin/bash
# Step 2a: Paired-end quality trimming and filtering with fastp.
# Input : FASTQ_DIR with paired *_1.fastq.gz / *_2.fastq.gz files
# Output: OUT_DIR/<sample>_fastp_1/_2.fastq.gz + HTML_DIR/<sample>_fastp.html
# Tools : fastp (v0.23.4)
# Usage : edit the configuration block below, then bash 02-fastp-pairsTCGA.sh

# === User configuration ===
FASTQ_DIR="/path/to/fastq"              # directory with paired *_1/_2.fastq.gz
OUT_DIR="/path/to/fastp_output"         # output directory for trimmed FASTQ
HTML_DIR="/path/to/fastp_html"          # output directory for fastp HTML reports
THREADS=16                              # threads per fastp process
PARALLEL=8                              # fastp processes running simultaneously

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${OUT_DIR:?Set OUT_DIR in the configuration block}"

mkdir -p "$OUT_DIR" "$HTML_DIR"
count=0

for forward_file in "$FASTQ_DIR"/*_1.fastq.gz; do
  [ -e "$forward_file" ] || continue
  filename=$(basename "$forward_file")
  filename_no_ext="${filename%_1.fastq.gz}"
  reverse_file="${FASTQ_DIR}/${filename_no_ext}_2.fastq.gz"
  output_forward="${OUT_DIR}/${filename_no_ext}_fastp_1.fastq.gz"
  output_reverse="${OUT_DIR}/${filename_no_ext}_fastp_2.fastq.gz"

  # Skip samples whose outputs already exist
  if [ -f "$output_forward" ] && [ -f "$output_reverse" ]; then
    echo "Skipped: $forward_file"
    echo "Skipped: $reverse_file"
    continue
  fi

  fastp \
    -i "$forward_file" -o "$output_forward" \
    -I "$reverse_file" -O "$output_reverse" \
    -Q --thread=$THREADS --length_required=45 --compression=6 \
    --html "${HTML_DIR}/${filename_no_ext}_fastp.html" &

  echo "Processed: $forward_file"
  echo "Processed: $reverse_file"
  ((count++))

  if [ "$count" -ge "$PARALLEL" ]; then
    wait
    count=0
  fi
done

wait
