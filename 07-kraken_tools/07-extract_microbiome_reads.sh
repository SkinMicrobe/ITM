#!/bin/bash
# Step 7a: Extract high-confidence microbial reads (bacteria, viruses, fungi,
#          archaea) from the host-removed FASTQ files, based on the Kraken2
#          classification from Step 5.
# Input : FASTQ_DIR with paired <sample>_host_remove_R1/_R2.fastq.gz files
#         KRAKEN_DIR with <sample>_.kraken.output.txt / .kraken.report.txt
#         (i.e. outputs of Steps 4-5)
# Output: MR_DIR/<sample>_mr_1.fastq and <sample>_mr_2.fastq
#         (inputs to the decontamination step 06)
# Tools : python3 + itm_helper/extract_kraken_reads.py
# Usage : edit the configuration block below, then bash 07-extract_microbiome_reads.sh

# === User configuration ===
FASTQ_DIR="/path/to/host_removed"       # directory with paired *_host_remove_R1/_R2.fastq.gz
KRAKEN_DIR="/path/to/kraken_output"     # Step 5 output directory (kraken outputs/reports)
MR_DIR="/path/to/microbiome_reads"      # output directory for extracted microbial reads

# Taxon IDs defining "microbiome reads": bacteria, viruses, fungi, archaea
TID_BACTERIA=2
TID_VIRUSES=10239
TID_FUNGI=4751
TID_ARCHAEA=2157

# Path to the bundled helper scripts (itm_helper)
ITM_HELPER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/itm_helper"

: "${FASTQ_DIR:?Set FASTQ_DIR in the configuration block}"
: "${KRAKEN_DIR:?Set KRAKEN_DIR in the configuration block}"
: "${MR_DIR:?Set MR_DIR in the configuration block}"

mkdir -p "$MR_DIR"

for fastq_r1 in "$FASTQ_DIR"/*_host_remove_R1.fastq.gz; do
    [ -e "$fastq_r1" ] || continue
    sample_id=$(basename "${fastq_r1}" _host_remove_R1.fastq.gz)

    fastq_r2="${FASTQ_DIR}/${sample_id}_host_remove_R2.fastq.gz"
    report_file="${KRAKEN_DIR}/${sample_id}_.kraken.report.txt"
    kraken_output="${KRAKEN_DIR}/${sample_id}_.kraken.output.txt"
    output_r1="${MR_DIR}/${sample_id}_mr_1.fastq"
    output_r2="${MR_DIR}/${sample_id}_mr_2.fastq"

    if [[ -f "${output_r1}" ]] && [[ -f "${output_r2}" ]]; then
        echo "Skipping sample ${sample_id} as result files already exist."
        continue
    fi

    python3 "${ITM_HELPER}/extract_kraken_reads.py" \
        -k "${kraken_output}" \
        -s1 "${fastq_r1}" \
        -s2 "${fastq_r2}" \
        -o "${output_r1}" \
        -o2 "${output_r2}" \
        -t "${TID_BACTERIA}" "${TID_VIRUSES}" "${TID_FUNGI}" "${TID_ARCHAEA}" \
        --include-children \
        -r "${report_file}" \
        --include-parents
done

echo "Microbial reads extracted to $MR_DIR"
