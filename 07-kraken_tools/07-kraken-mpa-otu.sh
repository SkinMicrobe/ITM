#!/bin/bash
exit 2

# Define your variables here
folder_rcr="${READ_INPUT_DIR}"
folder_r2="${REPORT_OUTPUT_DIR}"
kt_code_path="/root/1-Biosoft/KrakenTools-1.2"

# Create output directory if it doesn't exist
mkdir -p $folder_r2

# Continue with the rest of your script using sorted input
ls "${folder_rcr}"/${INPUT_PATTERN} | sort | while IFS= read -r filepath; do
  filename=$(basename "$filepath")
  # Rest of your script...
  sample_id="${filename%"${INPUT_SUFFIX}"}" 
  kraken_report="${folder_r2}/${sample_id}.kraken.report.txt" 
  kraken_out="${folder_r2}/${sample_id}.kraken.output.txt" 

  if [ -f "${folder_r2}/${sample_id}.kraken.report.txt" ]; then
    echo "Skipping sample ${sample_id} as ku2 output already exists."
    continue
  fi

  /root/1-Biosoft/kraken2-2.1.3/kraken2 --threads 32 --report-minimizer-data --report "$kraken_report" --use-names --output "$kraken_out"
  mpa_output="${folder_r2}/${sample_id}.kraken.mpa.txt" 
  python "${kt_code_path}/kreport2mpa.py" -o "$mpa_output"
  krona_output="${folder_r2}/${sample_id}.krona.txt" 
  python "${kt_code_path}/kreport2krona.py" -r $kraken_report -o $krona_output 

done
###########################################################


#!/bin/bash

# Define your variables here
folder_rcr="${READ_INPUT_DIR}"
folder_r2="${REPORT_OUTPUT_DIR}"
kt_code_path="/root/1-Biosoft/KrakenTools-1.2"

# Create output directory if it doesn't exist
mkdir -p $folder_r2

# Continue with the rest of your script using sorted input
ls "${folder_rcr}"/${INPUT_PATTERN} | sort -r | while IFS= read -r filepath; do
  filename=$(basename "$filepath")
  # Rest of your script...
  sample_id="${filename%"${INPUT_SUFFIX}"}" 
  kraken_report="${folder_r2}/${sample_id}.kraken.report.txt" 
  kraken_out="${folder_r2}/${sample_id}.kraken.output.txt" 

  if [ -f "${folder_r2}/${sample_id}.kraken.report.txt" ]; then
    echo "Skipping sample ${sample_id} as ku2 output already exists."
    continue
  fi

  /root/1-Biosoft/kraken2-2.1.3/kraken2 --threads 32 --report-minimizer-data --report "$kraken_report" --use-names --output "$kraken_out"
  mpa_output="${folder_r2}/${sample_id}.kraken.mpa.txt" 
  python "${kt_code_path}/kreport2mpa.py" -o "$mpa_output"
  krona_output="${folder_r2}/${sample_id}.krona.txt" 
  python "${kt_code_path}/kreport2krona.py" -r $kraken_report -o $krona_output 

done



# Combine MPA data
############################################################
bash
conda activate rna
folder3="${MERGE_INPUT_DIR}"
folder4="${MERGE_OUTPUT_DIR}"
kt_code_path="/root/1-Biosoft/KrakenTools-1.2"

python ${kt_code_path}/combine_mpa.py \
      -i $folder3/*.mpa.txt \
      -o $folder4/0-combine_mpa.txt



for file in "${folder3}"/*.mpa.txt; do
    sample_id=$(echo $file | sed 's/\.kraken\.mpa\.txt//')
    echo $sample_id >> "${folder4}"/0-sample_id.txt
done

sort -u "${folder4}"/0-sample_id.txt -o "${folder4}"/0-sample_id.txt

############################################################


# Combine OTU data
############################################################
bash

folder3="${MERGE_INPUT_DIR}"
folder4="${MERGE_OUTPUT_DIR}"
kt_code_path="/root/1-Biosoft/itm_helper"

python3 ${kt_code_path}/kraken2otu.py --outdir "$folder4"

mv "${folder3}"/otu_table* $folder4
#############################################################
