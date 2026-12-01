#!/bin/bash
exit 2


# Set the source directory, target directory and mapping file path
SOURCE_DIR="${FASTQ_INPUT_DIR:?Specify the input directory}"
TARGET_DIR="${FASTQ_OUTPUT_DIR:?Specify the output directory}"
MATCH_FILE="${SAMPLE_MAP:?Specify the mapping file}"

# Create the target directory if necessary
mkdir -p "$TARGET_DIR"

# Initialize the file descriptor map
declare -A FD_MAP


# Close all open file descriptors
for FD in ${FD_MAP[@]}; do
    exec {FD}>&-
done

echo "All files processed."
