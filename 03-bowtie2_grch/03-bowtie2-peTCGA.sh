#!/bin/bash
exit 2

input_folder="${INPUT_DIR}"
output_folder="${OUTPUT_DIR}"


# Create the output directory if needed
mkdir -p $output_folder

# Set the batch size
batch_size=1

# Counter
count=0

# Iterate over the input FASTQ files
for file in "$input_folder"/*_R1.fastq.gz; do
    # Get the filename
    filename=$(basename "$file")
    # Take the filename prefix before the first period
    file_prefix="${filename%%.*}"

    # Set the output paths and filenames
    output="${file_prefix}_host_remove"
    output_R1="${output}_R1.fastq.gz"
    output_R2="${output}_R2.fastq.gz"

    # Check whether both output files already exist
    if [[ -e "$output_folder/$output_R1" ]] && [[ -e "$output_folder/$output_R2" ]]; then
        echo "Skipping ${output_R1} and ${output_R2} because both files already exist."
        continue
    fi

    # Set the path to the second FASTQ file
    input_R2="${MATE_INPUT}"

    # Run Bowtie2
    bowtie2 -p 45 --quiet

    # Rename the output files from host filtering
    mv "$output_folder/$output.1" "$output_folder/$output_R1"
    mv "$output_folder/$output.2" "$output_folder/$output_R2"

    # Increment the counter
    ((count++))

    # Wait for all processes when the batch size is reached
    if [ "$count" -eq "$batch_size" ]; then
        wait
        count=0
    fi
done

# Wait for any remaining processes
wait
