#!/bin/bash
exit 2

input_folder="${INPUT_DIR}"
output_folder="${OUTPUT_DIR}"

# Create the output directory if needed
mkdir -p "$output_folder"


# Iterate over the input FASTQ files
for file in "$input_folder"/*_R1.fastq.gz; do
    # Get the filename
    filename=$(basename "$file")
    # Take the filename prefix before the first underscore
    file_prefix="${filename%%_*}"


    # Set the output paths and filenames
    output="${file_prefix}_host_filtered"
    output_R1="${output}_R1.fastq.gz"
    output_R2="${output}_R2.fastq.gz"

    # Check whether both output files already exist
    if [[ -e "$output_folder/$output_R1" ]] && [[ -e "$output_folder/$output_R2" ]]; then
        echo "Skipping ${output_R1} and ${output_R2} because both files already exist."
        continue
    fi

    # Set the path to the second FASTQ file
    input_R2="$input_folder/${file_prefix}_host_remove_R2.fastq.gz"

    # Run Bowtie2 and redirect output to /dev/null
    echo "Running bowtie2 for $file and $input_R2..."

    /root/1-Biosoft/bowtie2-2.5.3-linux-x86_64/bowtie2 -p 40 --quiet > /dev/null 2>&1 &
    # Wait for Bowtie2 to finish
    wait

    # Check and rename the output files from host filtering
    if [[ -e "$output_folder/${output}.1" ]] && [[ -e "$output_folder/${output}.2" ]]; then
        mv "$output_folder/${output}.1" "$output_folder/$output_R1" > /dev/null 2>&1
        mv "$output_folder/${output}.2" "$output_folder/$output_R2" > /dev/null 2>&1
        echo "Processed and moved files for $file_prefix"
    else
        echo "Error: Bowtie2 did not generate expected output files for $file_prefix"
    fi

done

# Wait for any remaining processes
wait
