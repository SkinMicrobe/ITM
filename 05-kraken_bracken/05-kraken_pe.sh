#!/bin/bash
# Step 5 (main path): Taxonomic classification with Kraken2 and species-level
#          abundance estimation with Bracken, using a Kraken PlusPF database.
# Input : FASTQ_DIR with paired <sample>_*_host_remove_R1/_R2.fastq.gz files
#         (i.e. outputs of Step 4; the host_remove/chm_remove tag is stripped
#         from the output sample names)
# Output: KRAKEN_DIR/<sample>*.kraken.output.txt, .kraken.report.txt,
#         .kraken.report.std.txt, .kraken.mpa.txt, .bracken.txt (species)
# Tools : kraken2 (v2.1.3), bracken, python3 + itm_helper/kreport2mpa.py
# Usage : edit the configuration block below, then bash 05-kraken_pe.sh

# === User configuration ===
FASTQ_DIR="/path/to/host_removed"       # directory with paired *_host_remove_R1/_R2.fastq.gz
KRAKEN_DIR="/path/to/kraken_output"     # output directory for reports/outputs
KRAKEN2_DB="/path/to/k2_pluspf"         # Kraken2 PlusPF database directory
THREADS=32                              # threads for kraken2/bracken
READ_LEN=100                            # Bracken read length (-r); set to your
                                         # library's read length

# Path to the bundled helper scripts (itm_helper)
ITM_HELPER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/itm_helper"

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${KRAKEN_DIR:?Set KRAKEN_DIR in the configuration block}"
: "${KRAKEN2_DB:?Set KRAKEN2_DB in the configuration block}"

mkdir -p "$KRAKEN_DIR"

files=$(find "$FASTQ_DIR" -name "*_host_remove_R1.fastq.gz")
count=0
total=$(echo $files | wc -w)

for file in $files; do
    count=$((count+1))
    echo "Processing file $count of $total: $file"
    file_name=$(basename "$file")
    file_path=$(dirname "$file")

    # Build paired input paths
    file_base="${file_name%_R1.fastq.gz}"
    input_fq1="$file_path/${file_base}_R1.fastq.gz"
    input_fq2="$file_path/${file_base}_R2.fastq.gz"

    # Strip the host-removal tag from output names
    output_file_name=${file_base//"host_remove"/}
    output_file=$KRAKEN_DIR/${output_file_name}.kraken.output.txt
    report=$KRAKEN_DIR/${output_file_name}.kraken.report.txt
    report_std=$KRAKEN_DIR/${output_file_name}.kraken.report.std.txt
    mpa_output=$KRAKEN_DIR/${output_file_name}.kraken.mpa.txt
    bracken_output=$KRAKEN_DIR/${output_file_name}.bracken.txt

    if [ -f "$report_std" ]; then
        echo "$report_std already exists, skipping."
        continue
    fi

    # Kraken2 classification
    kraken2 --db "$KRAKEN2_DB" --threads "$THREADS" \
        --report-minimizer-data --report "$report" \
        --use-names --output "$output_file" \
        --paired "$input_fq1" "$input_fq2"

    # Standard report (subset of columns) and mpa-style profile
    cut -f1-3,6-8 "$report" > "$report_std"
    python3 "$ITM_HELPER/kreport2mpa.py" -r "$report_std" -o "$mpa_output"

    # Bracken species-level abundance estimation
    bracken -d "$KRAKEN2_DB" -i "$report" -o "$bracken_output" \
        -r "$READ_LEN" -l S -t "$THREADS"
done
