#!/bin/bash
# Step 7 (main path): Re-classify the decontaminated microbial reads with
#          Kraken2, then build per-sample mpa/Krona profiles and cohort-level
#          merged mpa and OTU abundance tables with the bundled helper scripts.
# Input : RCR_DIR with paired <sample>_rcr_1/_rcr_2.fastq.gz files
#         (i.e. decontaminated reads from Step 6)
# Output: KRAKEN_DIR/<sample>.kraken.report.txt, .kraken.output.txt,
#             .kraken.mpa.txt, .krona.txt
#         TABLE_DIR/0-combine_mpa.txt, 0-sample_id.txt, otu_table_*.txt
# Tools : kraken2 (v2.1.3), python3 + itm_helper/{kreport2mpa,kreport2krona,
#         combine_mpa,kraken2otu}.py
# Usage : edit the configuration block below, then bash 07-kraken-mpa-otu.sh

# === User configuration ===
RCR_DIR="/path/to/decontaminated_reads" # directory with <sample>_rcr_1/_rcr_2.fastq.gz
KRAKEN_DIR="/path/to/kraken2_output"    # output directory for Kraken2 results
TABLE_DIR="/path/to/abundance_tables"   # output directory for merged tables
KRAKEN2_DB="/path/to/k2_pluspf"         # Kraken2 PlusPF database directory
THREADS=32                              # threads for kraken2

# Path to the bundled helper scripts (itm_helper)
ITM_HELPER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/itm_helper"

: "${RCR_DIR:?Set RCR_DIR in the configuration block}"
: "${KRAKEN_DIR:?Set KRAKEN_DIR in the configuration block}"
: "${TABLE_DIR:?Set TABLE_DIR in the configuration block}"
: "${KRAKEN2_DB:?Set KRAKEN2_DB in the configuration block}"

mkdir -p "$KRAKEN_DIR" "$TABLE_DIR"

# --- Part 1: Kraken2 on decontaminated reads, per-sample mpa and Krona ---
ls "${RCR_DIR}"/*_rcr_1.fastq.gz | sort | while IFS= read -r filepath; do
    filename=$(basename "$filepath")
    sample_id="${filename%_rcr_1.fastq.gz}"
    kraken_report="${KRAKEN_DIR}/${sample_id}.kraken.report.txt"
    kraken_out="${KRAKEN_DIR}/${sample_id}.kraken.output.txt"
    faq_rcr1="${RCR_DIR}/${sample_id}_rcr_1.fastq.gz"
    faq_rcr2="${RCR_DIR}/${sample_id}_rcr_2.fastq.gz"

    if [ -f "$kraken_report" ]; then
        echo "Skipping sample ${sample_id} as output already exists."
        continue
    fi

    kraken2 --db "$KRAKEN2_DB" --threads "$THREADS" --paired \
        --report-minimizer-data --report "$kraken_report" \
        --use-names --output "$kraken_out" "$faq_rcr1" "$faq_rcr2"

    mpa_output="${KRAKEN_DIR}/${sample_id}.kraken.mpa.txt"
    python3 "$ITM_HELPER/kreport2mpa.py" -r "$kraken_report" -o "$mpa_output"
    krona_output="${KRAKEN_DIR}/${sample_id}.krona.txt"
    python3 "$ITM_HELPER/kreport2krona.py" -r "$kraken_report" -o "$krona_output"
done

# --- Part 2: merge per-sample mpa profiles into one table ---
python3 "$ITM_HELPER/combine_mpa.py" \
    -i "$KRAKEN_DIR"/*.kraken.mpa.txt \
    -o "$TABLE_DIR/0-combine_mpa.txt"

for file in "$KRAKEN_DIR"/*.kraken.mpa.txt; do
    sample_id=$(basename "$file" .kraken.mpa.txt)
    echo "$sample_id" >> "$TABLE_DIR/0-sample_id.txt"
done
sort -u "$TABLE_DIR/0-sample_id.txt" -o "$TABLE_DIR/0-sample_id.txt"

# --- Part 3: OTU-style abundance tables at p/f/g/s levels ---
for level in p f g s; do
    python3 "$ITM_HELPER/kraken2otu.py" \
        --extension kraken.report.txt \
        --inputfolder "$KRAKEN_DIR" \
        --level "$level" \
        --outdir "$TABLE_DIR"
done
mv "$KRAKEN_DIR"/otu_table* "$TABLE_DIR" 2>/dev/null

echo "Abundance tables written to $TABLE_DIR"
