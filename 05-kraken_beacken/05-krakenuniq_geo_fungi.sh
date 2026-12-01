#!/bin/bash
exit 2

input_folder="${INPUT_DIR}"
output_folder="${OUTPUT_DIR}"
report_folder=$output_folder
mkdir -p "$output_folder" "$report_folder"

files=$(find "$input_folder" -type f -name "${INPUT_PATTERN}")
count=0
total=$(echo $files | wc -w)

# Number of concurrent jobs
max_jobs=1
current_jobs=0

for file in $files; do
    count=$((count+1))
    echo "Processing file $count of $total: $file"
    file_name=$(basename "$file")
    file_path=$(dirname "$file")
    output_file_name="${SAMPLE_OUTPUT_NAME}"
    report=$report_folder/${output_file_name}.kraken.report.txt
    report_std=$report_folder/${output_file_name}.kraken.report.std.txt
    mpa_output=$report_folder/${output_file_name}.kraken.mpa.txt

    if [ -f "$report_std" ]; then
        echo "$report_std already exists. Skipping."
        continue
    fi

    krakenuniq \
        --threads 40 --preload --report-file "$report" \
        "${CLASSIFICATION_ARGS[@]}" &

    current_jobs=$((current_jobs+1))
    if [ "$current_jobs" -ge "$max_jobs" ]; then
        wait
        current_jobs=0
    fi

    cut -f "${REPORT_FIELDS}" "$report" > "$report_std"
    python "/root/miniconda3/bin/kreport2mpa.py" -r "$report_std" -o "$mpa_output"
done

# Wait for all background jobs to finish
wait
