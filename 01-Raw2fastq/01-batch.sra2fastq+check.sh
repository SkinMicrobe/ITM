#!/bin/bash
exit 2


input_folder="${SRA_INPUT_DIR:?Specify the input directory}"
output_folder="${FASTQ_OUTPUT_DIR:?Specify the output directory}"
temp_folder="/mnt/DATA2/temp/"

# Create the output directory if necessary
mkdir -p "$output_folder"
# Create the temporary directory if necessary
mkdir -p "$temp_folder"

# Find all .sra files, including those in subdirectories
find "$input_folder" -name "*.sra" | while read -r sra_file; do
    # Check that the path is a regular file
    if [[ -f "$sra_file" ]]; then
        # Get the file name without its extension
        filename=$(basename -- "$sra_file")
        filename_noext="${filename%.sra}"

        # Set the output path prefix for uncompressed files
        output_file_prefix="$output_folder/${filename_noext}"

        # Check whether output files already exist
        output_exists=false
        for fastq_file in "${output_file_prefix}"*.fastq.gz; do
            if [[ -f "$fastq_file" ]]; then
                output_exists=true
                break
            fi
        done

        if [ "$output_exists" = true ]; then
            echo "Skipped: $sra_file (output files already exist)"
            continue
        fi

        # Run the conversion using the specified output and temporary directories
        /root/1-Biosoft/sratoolkit.3.1.0-ubuntu64/bin/fasterq-dump "$sra_file" -p -e 96 -O "$output_folder" --temp "$temp_folder"

        for fastq_file in "${output_file_prefix}"*.fastq; do
            if [[ -f "$fastq_file" ]]; then
                pigz -p 96 "$fastq_file"
            fi
        done

        echo "Processed: $sra_file"
    fi
done

# List .sra files without converted output
echo ".sra files without converted output:"
find "$input_folder" -name "*.sra" | while read -r sra_file; do
    filename=$(basename -- "$sra_file")
    filename_noext="${filename%.sra}"
    output_file_prefix="$output_folder/${filename_noext}"
    
    # Check for corresponding .fastq.gz files
    fastq_files_count=$(find "${output_file_prefix}"*.fastq.gz 2>/dev/null | wc -l)
    if [ "$fastq_files_count" -eq 0 ]; then
        echo "$sra_file"
    fi
done

