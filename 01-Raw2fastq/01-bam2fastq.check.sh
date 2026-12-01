#!/bin/bash
exit 2


# Input directory
input_dir="${BAM_INPUT_DIR:?Specify the input directory}"
# Output directory
output_dir="${FASTQ_OUTPUT_DIR:?Specify the output directory}"

# Create the output directory if necessary
mkdir -p "$output_dir"

# Initialize the counter
count=0
max_jobs=4

# Process each BAM file in the input directory
for bam_file in "$input_dir"/*.bam; do
  # Get the file name without its path
  filename=$(basename -- "$bam_file")
  # Remove the extension to form the output file name
  base_name="${filename%.bam}"
  
  # Set the output FASTQ paths
  fastq_r1="$output_dir/${base_name}_R1.fastq.gz"
  fastq_r2="$output_dir/${base_name}_R2.fastq.gz"

  # Check whether the output files already exist
  if [[ -f "$fastq_r1" && -f "$fastq_r2" ]]; then
    echo "Output files for $filename already exist, skipping conversion."
    continue
  fi

  # Pipe sorted alignments directly to samtools fastq
  (
    samtools sort -n -@ 32 "$bam_file" | \
    samtools fastq -@ 48 -
  ) &

  # Increment the counter
  ((count++))

  # Wait for all background jobs when the concurrency limit is reached
  if ((count == max_jobs)); then
    wait
    count=0
  fi
done

# Wait for all background jobs to finish
wait

echo "Conversion completed."
