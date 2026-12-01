#!/bin/bash
exit 2

input_dir="${FASTP_INPUT_DIR:?Specify the input directory}"
output_dir="${FASTP_OUTPUT_DIR:?Specify the output directory with a trailing slash}"  # Use a trailing slash when constructing output paths
html_dir="${FASTP_HTML_DIR:?Specify the report directory with a trailing slash}"
mkdir -p "$output_dir"
count=0 # Number of running processes

for forward_file in "$input_dir"/*_1.fastq.gz; do
  # Get the file name and its extension
  filename=$(basename "$forward_file")
  filename_no_ext="${filename%_1.fastq.gz}"
  # Construct the reverse-read file name
  reverse_file="${input_dir}/${filename_no_ext}_2.fastq.gz"
  # Construct the output paths with fastp in the file names
  output_forward="${output_dir}${filename_no_ext}_fastp_1.fastq.gz"
  output_reverse="${output_dir}${filename_no_ext}_fastp_2.fastq.gz"
  
  # Skip this pair if both output files exist
  if [ -f "$output_forward" ] && [ -f "$output_reverse" ]; then
    echo "Skipped: $forward_file"
    echo "Skipped: $reverse_file"
    continue
  fi
  
  fastp --thread=48 --compression=6 --html "${html_dir}${filename_no_ext}_fastp.html" &
  echo "Processed: $forward_file"
  echo "Processed: $reverse_file"
  ((count++)) # Increment the running process count
  
  if [ $count -ge 80 ]; then
    wait # Wait for the current jobs to finish
    count=0 # Reset the counter
  fi

done

wait  # Wait for the remaining jobs to finish