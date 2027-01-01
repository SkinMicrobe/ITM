#!/bin/bash
# Step 5 (auxiliary variant): KrakenUniq classification against a microbial
#          reference database, for paired host-removed reads (GEO cohorts).
# Input : FASTQ_DIR with paired <sample>_chm_remove_R1/_R2.fastq.gz files
#         (i.e. outputs of Step 4)
# Output: KRAKEN_DIR/<sample>*.kraken.report.txt, .kraken.report.std.txt, .kraken.mpa.txt
# Tools : krakenuniq, python3 + itm_helper/kreport2mpa.py
# Usage : edit the configuration block below, then bash 05-krakenuniq_geo_micb.sh
# Note  : auxiliary variant; the README main path uses Kraken2 + Bracken.

# === User configuration ===
FASTQ_DIR="/path/to/host_removed"       # directory with paired *_chm_remove_R1/_R2.fastq.gz
KRAKEN_DIR="/path/to/krakenuniq_output" # output directory for reports
KRAKENUNIQ_DB="/path/to/microbial_db"   # microbial KrakenUniq database directory
THREADS=40                              # threads for krakenuniq
MAX_JOBS=1                              # samples running simultaneously

# Path to the bundled helper scripts (itm_helper)
ITM_HELPER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/itm_helper"

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${KRAKEN_DIR:?Set KRAKEN_DIR in the configuration block}"
: "${KRAKENUNIQ_DB:?Set KRAKENUNIQ_DB in the configuration block}"

mkdir -p "$KRAKEN_DIR"

files=$(find "$FASTQ_DIR" -name "*_chm_remove_R1.fastq.gz")
count=0
total=$(echo $files | wc -w)
current_jobs=0

for file in $files; do
    count=$((count+1))
    echo "Processing file $count of $total: $file"
    file_name=$(basename "$file")
    file_path=$(dirname "$file")

    file_base="${file_name%_R1.fastq.gz}"
    input_fq1="$file_path/${file_base}_R1.fastq.gz"
    input_fq2="$file_path/${file_base}_R2.fastq.gz"

    output_file_name=${file_base//"chm_remove"/}
    report=$KRAKEN_DIR/${output_file_name}.kraken.report.txt
    report_std=$KRAKEN_DIR/${output_file_name}.kraken.report.std.txt
    mpa_output=$KRAKEN_DIR/${output_file_name}.kraken.mpa.txt

    if [ -f "$report_std" ]; then
        echo "$report_std already exists, skipping."
        continue
    fi

    krakenuniq \
        --db "$KRAKENUNIQ_DB" \
        --threads "$THREADS" \
        --preload \
        --report-file "$report" \
        --paired "$input_fq1" "$input_fq2" &

    current_jobs=$((current_jobs+1))
    if [ "$current_jobs" -ge "$MAX_JOBS" ]; then
        wait
        current_jobs=0
    fi

    cut -f1-3,6-8 "$report" > "$report_std"
    python3 "$ITM_HELPER/kreport2mpa.py" -r "$report_std" -o "$mpa_output"
done

wait
