#!/bin/bash
exit 2

input_folder="${INPUT_DIR}"
output_folder="${OUTPUT_DIR}"
report_folder=$output_folder
mkdir -p "$output_folder" "$report_folder"

files=$(find "$input_folder" -type f -name "${INPUT_PATTERN}")
count=0
total=$(echo $files | wc -w)

for file in $files; do
    count=$((count+1))
    echo "Processing file $count of $total: $file"
    file_name=$(basename "$file")
    file_path=$(dirname "$file")
    output_file_name="${SAMPLE_OUTPUT_NAME}"
    output_file=$output_folder/${output_file_name}.kraken.output.txt
    report=$report_folder/${output_file_name}.kraken.report.txt
    report_std=$report_folder/${output_file_name}.kraken.report.std.txt
    mpa_output=$report_folder/${output_file_name}.kraken.mpa.txt

    if [ -f "$report_std" ]; then
        echo "$report_std already exists. Skipping."
        continue
    fi

    /home/rstudio/SAHMI/kraken2-2.1.3/kraken2 \
        --threads 32 --report-minimizer-data --report "$report" \
        --use-names --output "$output_file" "${CLASSIFICATION_ARGS[@]}"

    cut -f "${REPORT_FIELDS}" "$report" > "$report_std"
    python "${code_path}/kreport2mpa.py" -r "$report_std" -o "$mpa_output"
done
