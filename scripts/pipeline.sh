#!/usr/bin/bash
# Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.

# Identify viruses in paired-end or nanopore reads for the GO-VIRAL project:
# trim the reads, remove human reads, and search the remaining reads against
# viral and bacterial BLAST databases.
#
# Usage:
#     sbatch pipeline.sh -f1 FILE -f2 FILE -n NAME [-st] [-sa] [-sb] [-sv]
#         [-sfd] [-pd] [-sr]
#     bash pipeline.sh -h
#
# Input:
#     -f1, -f2: the paired-end FASTQ files. With -pd, -f1 is the nanopore
#     input for poretools, and -f2 must still name an existing file.
#     -n: the project name (letters and digits only).
#     The tool paths, the hg38 Bowtie2 index, the BLAST databases, the
#     organism lookup table and PipelineResults.jar are set at the top of
#     this script. Relative paths are resolved from the working directory.
#
# Output:
#     A folder named after the project with the trimmed and unaligned reads,
#     the Bowtie2 alignment and the BLAST results and hit summaries. The
#     count tables topCountTable.txt, bacCountTable.txt and virCountTable.txt
#     are written to the working directory and shown with
#     PipelineResults.jar at the end of the run.
#
# Requirements:
#     SLURM, BLAST+, Java, Trimmomatic 0.32, Bowtie2 and, for nanopore
#     data, poretools.

#SBATCH --job-name=ngs-viral-pipeline
#SBATCH --cpus-per-task=8
#SBATCH --mem=2G
#SBATCH --chdir=.
#SBATCH --output=slurm-%x-%j.out
#SBATCH --error=slurm-%x-%j.err
#SBATCH --mail-type=END
#SBATCH --partition=all

# Fail early on command errors, unset vars, and pipe errors.
set -euo pipefail

# Use allocated SLURM CPU count if available, otherwise default to 8.
THREADS="${SLURM_CPUS_PER_TASK:-8}"

# Feature flags (0 = off, 1 = on).
PORE_DATA=0
SKIP_TRIM=0
SKIP_ALIGN=0
SKIP_BACTERIAL=0
SKIP_VIRAL=0
SKIP_RESULT_UI=0
SKIP_FAST_DETECTION=0

# Runtime values filled during argument parsing.
PROJECT_NAME=""
INPUT_FILE_1=""
INPUT_FILE_2=""
TOTAL_LENGTH=0

# Tool and resource paths.
BLASTN_BIN="/usr/local/blast/current/c++/bin/blastn"
TRIMMOMATIC_JAR="/usr/local/Trimmomatic/Trimmomatic-0.32/trimmomatic-0.32.jar"
HG38_INDEX="./indexes/hg38"
TOP20_DB="databases/viral/top20.fasta"
VIRAL_DB="databases/viral/viral.fasta"
BACTERIAL_DB="databases/bacterie/SILVA_128_SSURef_Nr99_tax_silva.fasta"
ORGANISM_LOOKUP="databases/viral/organismLookupTable"
RESULTS_JAR="PipelineResults.jar"

# Output files for summary tables.
TOP_COUNT_TABLE="topCountTable.txt"
BAC_COUNT_TABLE="bacCountTable.txt"
VIR_COUNT_TABLE="virCountTable.txt"

# Print an error message and stop the script.
#
# Args:
#     $*: The error message.
die() {
  echo "Error: $*" >&2
  exit 1
}

# Print the current date and time between the pipeline steps.
log_time() {
  date
}

# Print the options and an example command.
print_usage() {
  echo
  echo "NGSViralPipeline identifies viruses in sequence data."
  echo
  echo "Options:"
  echo "  -h, --h, -help, --help      Show help and exit."
  echo "  -n, --n, -name, --name      Project name (required)."
  echo "  -f1, --f1                   Paired-end read file 1 (required)."
  echo "  -f2, --f2                   Paired-end read file 2 (required)."
  echo "  -st, --st                   Skip trimming."
  echo "  -sa, --sa                   Skip alignment."
  echo "  -sb, --sb                   Skip bacterial detection."
  echo "  -sv, --sv                   Skip viral detection."
  echo "  -sfd, --sfd                 Skip fast detection."
  echo "  -pd, --pd                   Treat input as nanopore data."
  echo "  -sr, --sr                   Skip results UI."
  echo
  echo "Example:"
  echo "  sbatch pipeline.sh -f1 input1.fq -f2 input2.fq -n project"
  echo
}

# Convert a FASTQ file to FASTA by keeping the header and sequence lines.
#
# Args:
#     $1: The FASTQ file.
#     $2: The FASTA file to write.
fastq_to_fasta() {
  local input_fastq="$1"
  local output_fasta="$2"

  sed -n '1~4s/^@/>/p;2~4p' "${input_fastq}" > "${output_fasta}"
}

# Read the command-line options into the global settings. Without options,
# print the help and exit with status 1.
#
# Args:
#     $@: The command-line options.
parse_args() {
  # Show usage when no options are provided.
  if [[ $# -eq 0 ]]; then
    print_usage
    exit 1
  fi

  # Parse all command-line options.
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--h|-help|--help)
        print_usage
        exit 0
        ;;
      -n|--n|-name|--name)
        [[ $# -ge 2 ]] || die "Missing value for $1"
        PROJECT_NAME="$2"
        shift
        ;;
      -f1|--f1)
        [[ $# -ge 2 ]] || die "Missing value for $1"
        INPUT_FILE_1="$2"
        shift
        ;;
      -f2|--f2)
        [[ $# -ge 2 ]] || die "Missing value for $1"
        INPUT_FILE_2="$2"
        shift
        ;;
      -st|--st)
        SKIP_TRIM=1
        ;;
      -sa|--sa)
        SKIP_ALIGN=1
        ;;
      -sb|--sb)
        SKIP_BACTERIAL=1
        ;;
      -sv|--sv)
        SKIP_VIRAL=1
        ;;
      -sfd|--sfd)
        SKIP_FAST_DETECTION=1
        ;;
      -pd|--pd)
        PORE_DATA=1
        ;;
      -sr|--sr)
        SKIP_RESULT_UI=1
        ;;
      *)
        die "Argument not recognised: $1"
        ;;
    esac
    shift
  done
}

# Check the required options and stop if an input file, tool, database,
# the lookup table or PipelineResults.jar is missing.
validate_inputs() {
  # Ensure required values are provided.
  [[ -n "${PROJECT_NAME}" ]] || die "Project name is required."
  [[ -n "${INPUT_FILE_1}" ]] || die "Input file 1 is required."
  [[ -n "${INPUT_FILE_2}" ]] || die "Input file 2 is required."

  # Restrict project name to simple safe characters.
  [[ "${PROJECT_NAME}" =~ ^[a-zA-Z0-9]+$ ]] || \
    die "Project name may only contain a-z, A-Z, and 0-9."

  # Validate input files.
  [[ -e "${INPUT_FILE_1}" ]] || \
    die "Input file does not exist: ${INPUT_FILE_1}"
  [[ -e "${INPUT_FILE_2}" ]] || \
    die "Input file does not exist: ${INPUT_FILE_2}"

  # Validate required tools/resources before starting heavy work.
  [[ -x "${BLASTN_BIN}" ]] || die "blastn not executable: ${BLASTN_BIN}"
  [[ -f "${TRIMMOMATIC_JAR}" ]] || die "Trimmomatic JAR not found."
  [[ -f "${TOP20_DB}" ]] || die "Top20 viral DB not found."
  [[ -f "${VIRAL_DB}" ]] || die "Viral DB not found."
  [[ -f "${BACTERIAL_DB}" ]] || die "Bacterial DB not found."
  [[ -f "${ORGANISM_LOOKUP}" ]] || die "Organism lookup table not found."
  [[ -f "${RESULTS_JAR}" ]] || die "Results JAR not found."
}

# Create the project folder.
init_project_dir() {
  # Stop if output folder already exists to prevent accidental overwrite.
  [[ ! -e "${PROJECT_NAME}" ]] || \
    die "Project directory already exists: ${PROJECT_NAME}"
  mkdir "${PROJECT_NAME}"
}

# Split the reads into chunks, search them in parallel against a viral BLAST
# database and summarise the hits per accession with the organism names from
# the lookup table.
#
# Args:
#     $1: The FASTA file to search.
#     $2: The BLAST database.
#     $3: The suffix for the output file names.
#
# Outputs:
#     Writes ViralBlast<suffix>.txt, hits<suffix>.txt,
#     ViralBlastSummary<suffix>.txt and ViralBlastSorted<suffix>.txt to the
#     project folder.
viral_blast() {
  local reads_file="$1"
  local blast_db="$2"
  local suffix="$3"

  local total_size
  local divide_size
  local file
  local query_tag

  total_size="$(wc -l < "${PROJECT_NAME}/TrimOutput.fasta")"
  divide_size=$(( ((total_size / THREADS) / 2) * 2 + 2 ))
  [[ "${divide_size}" -lt 2 ]] && divide_size=2

  # Split input so BLAST can run in parallel chunks.
  split "${reads_file}" -l "${divide_size}" "${PROJECT_NAME}/query"

  for file in "${PROJECT_NAME}"/query*; do
    query_tag="${file##${PROJECT_NAME}/query}"
    "${BLASTN_BIN}" \
      -db "${blast_db}" \
      -query "${file}" \
      -outfmt 6 \
      -evalue 1.00e-30 \
      -out "${PROJECT_NAME}/out${query_tag}" &
  done
  wait

  cat "${PROJECT_NAME}"/out* > "${PROJECT_NAME}/ViralBlast${suffix}.txt"

  awk '{print $2}' "${PROJECT_NAME}/ViralBlast${suffix}.txt" \
    | grep -Eo "[[:alpha:]]+_[[:digit:]]+" \
    | sort \
    | uniq -c \
    | sort -n -r \
    > "${PROJECT_NAME}/hits${suffix}.txt"

  while read -r hit_line; do
    local organism_code
    local organism_name

    organism_code="$(awk '{print $2}' <<< "${hit_line}")"
    organism_name="$(grep -E "${organism_code}" "${ORGANISM_LOOKUP}" \
      | awk -F "\t" '{print $2}')"

    echo -e "${hit_line}\t${organism_name}" \
      >> "${PROJECT_NAME}/ViralBlastSummary${suffix}.txt"
  done < "${PROJECT_NAME}/hits${suffix}.txt"

  sort -k 2,2 "${PROJECT_NAME}/ViralBlast${suffix}.txt" \
    > "${PROJECT_NAME}/ViralBlastSorted${suffix}.txt"
}

# Convert the nanopore input to FASTQ with poretools when -pd is set.
#
# Outputs:
#     Writes TrimOutput01_paired.fq to the project folder.
run_pore_conversion() {
  if [[ "${PORE_DATA}" -eq 1 ]]; then
    echo "Executing pore data conversion"
    poretools fastq "${INPUT_FILE_1}" \
      > "${PROJECT_NAME}/TrimOutput01_paired.fq"
  else
    echo "Skipping pore data conversion"
  fi
}

# Trim the paired-end reads with Trimmomatic, or copy them unchanged with
# -st. Nanopore data is not trimmed.
#
# Outputs:
#     Writes TrimOutput01_paired.fq and TrimOutput02_paired.fq (and the
#     unpaired reads after trimming) to the project folder.
run_trimming() {
  if [[ "${PORE_DATA}" -eq 1 ]]; then
    echo "Using nanopore data; no trimming required"
    return
  fi

  if [[ "${SKIP_TRIM}" -eq 1 ]]; then
    cat "${INPUT_FILE_1}" > "${PROJECT_NAME}/TrimOutput01_paired.fq"
    cat "${INPUT_FILE_2}" > "${PROJECT_NAME}/TrimOutput02_paired.fq"
    return
  fi

  echo "Executing trimming"

  java -jar "${TRIMMOMATIC_JAR}" PE \
    -threads "${THREADS}" \
    "${INPUT_FILE_1}" \
    "${INPUT_FILE_2}" \
    "${PROJECT_NAME}/TrimOutput01_paired.fq" \
    "${PROJECT_NAME}/TrimOutput01_unpaired.fq" \
    "${PROJECT_NAME}/TrimOutput02_paired.fq" \
    "${PROJECT_NAME}/TrimOutput02_unpaired.fq" \
    LEADING:3 \
    TRAILING:3 \
    SLIDINGWINDOW:4:15 \
    MINLEN:36
}

# Search the reads against the top 20 viral database before the human reads
# are removed, unless -sfd is set.
#
# Outputs:
#     Writes TrimOutput.fasta and the BLAST results to the project folder,
#     and topCountTable.txt to the working directory.
run_fast_detection() {
  if [[ "${SKIP_FAST_DETECTION}" -eq 1 ]]; then
    echo "Skipping fast detection"
    return
  fi

  if [[ "${PORE_DATA}" -eq 1 ]]; then
    echo "Executing fast detection on nanopore data"
    fastq_to_fasta \
      "${PROJECT_NAME}/TrimOutput01_paired.fq" \
      "${PROJECT_NAME}/TrimOutput.fasta"
  else
    echo "Executing fast detection"
    cat \
      "${PROJECT_NAME}/TrimOutput01_paired.fq" \
      "${PROJECT_NAME}/TrimOutput02_paired.fq" \
      | sed -n '1~4s/^@/>/p;2~4p' \
      > "${PROJECT_NAME}/TrimOutput.fasta"
  fi

  viral_blast "${PROJECT_NAME}/TrimOutput.fasta" "${TOP20_DB}" "NoFilterTop20"

  awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' \
    "${PROJECT_NAME}/ViralBlastSummaryNoFilterTop20.txt" \
    > "${TOP_COUNT_TABLE}"

  TOTAL_LENGTH="$(wc -l < "${PROJECT_NAME}/TrimOutput.fasta")"
}

# Align the reads to hg38 with Bowtie2 and keep the reads that do not
# align. With -sa, convert the trimmed reads to FASTA without alignment.
#
# Outputs:
#     Writes TrimOutput.fasta, and after alignment samfile.sam and the
#     Unaligned*.fq files, to the project folder.
run_alignment() {
  if [[ "${PORE_DATA}" -eq 1 && "${SKIP_ALIGN}" -eq 1 ]]; then
    echo "Skipping nanopore data alignment"
    fastq_to_fasta \
      "${PROJECT_NAME}/TrimOutput01_paired.fq" \
      "${PROJECT_NAME}/TrimOutput.fasta"
    return
  fi

  if [[ "${SKIP_ALIGN}" -eq 1 ]]; then
    echo "Skipping alignment"
    fastq_to_fasta \
      "${PROJECT_NAME}/TrimOutput01_paired.fq" \
      "${PROJECT_NAME}/TrimOutput01_paired.fasta"
    fastq_to_fasta \
      "${PROJECT_NAME}/TrimOutput02_paired.fq" \
      "${PROJECT_NAME}/TrimOutput02_paired.fasta"
    cat \
      "${PROJECT_NAME}/TrimOutput01_paired.fasta" \
      "${PROJECT_NAME}/TrimOutput02_paired.fasta" \
      > "${PROJECT_NAME}/TrimOutput.fasta"
    return
  fi

  if [[ "${PORE_DATA}" -eq 1 ]]; then
    echo "Executing alignment with nanopore data"
    bowtie2 \
      --local \
      -p "${THREADS}" \
      -x "${HG38_INDEX}" \
      -1 "${PROJECT_NAME}/TrimOutput01_paired.fq" \
      -S "${PROJECT_NAME}/samfile.sam" \
      --un-conc "${PROJECT_NAME}/Unaligned.fq"

    cat "${PROJECT_NAME}/Unaligned.1.fq" > "${PROJECT_NAME}/Unaligned.fq"
  else
    echo "Executing alignment"
    bowtie2 \
      --local \
      -p "${THREADS}" \
      -x "${HG38_INDEX}" \
      -1 "${PROJECT_NAME}/TrimOutput01_paired.fq" \
      -2 "${PROJECT_NAME}/TrimOutput02_paired.fq" \
      -S "${PROJECT_NAME}/samfile.sam" \
      --un-conc "${PROJECT_NAME}/Unaligned.fq"

    cat \
      "${PROJECT_NAME}/Unaligned.1.fq" \
      "${PROJECT_NAME}/Unaligned.2.fq" \
      > "${PROJECT_NAME}/Unaligned.fq"
  fi

  fastq_to_fasta \
    "${PROJECT_NAME}/Unaligned.fq" \
    "${PROJECT_NAME}/TrimOutput.fasta"
  TOTAL_LENGTH="$(wc -l < "${PROJECT_NAME}/TrimOutput.fasta")"
}

# Search the reads against the bacterial (SILVA) database and count the
# bacterial hits, unless -sb is set.
#
# Outputs:
#     Writes BacterialBlast.txt and BactCount.txt to the project folder,
#     and bacCountTable.txt to the working directory.
run_bacterial_detection() {
  if [[ "${SKIP_BACTERIAL}" -eq 1 ]]; then
    echo "Skipping bacterial detection"
    return
  fi

  echo "Executing bacterial detection"

  "${BLASTN_BIN}" \
    -query "${PROJECT_NAME}/TrimOutput.fasta" \
    -db "${BACTERIAL_DB}" \
    -out "${PROJECT_NAME}/BacterialBlast.txt" \
    -evalue 1.00e-30

  grep -E ">" "${PROJECT_NAME}/BacterialBlast.txt" \
    | grep -E "Bacteria" \
    | tr ';' ' ' \
    | awk '{print $3, $4, $5, $6, $7, $8, $9}' \
    | sort \
    | uniq -c \
    | sort -nr \
    > "${PROJECT_NAME}/BactCount.txt"

  awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' \
    "${PROJECT_NAME}/BactCount.txt" \
    > "${BAC_COUNT_TABLE}"
}

# Search the reads against the full viral database, unless -sv is set.
#
# Outputs:
#     Writes the BLAST results to the project folder and virCountTable.txt
#     to the working directory.
run_viral_detection() {
  if [[ "${SKIP_VIRAL}" -eq 1 ]]; then
    echo "Skipping viral detection"
    return
  fi

  echo "Executing viral detection"

  viral_blast "${PROJECT_NAME}/TrimOutput.fasta" "${VIRAL_DB}" "FilterAll"

  awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' \
    "${PROJECT_NAME}/ViralBlastSummaryFilterAll.txt" \
    > "${VIR_COUNT_TABLE}"
}

# Show the count tables with PipelineResults.jar, unless -sr is set.
run_result_ui() {
  if [[ "${SKIP_RESULT_UI}" -eq 1 ]]; then
    echo "Skipping UI result screen"
    return
  fi

  java -jar "${RESULTS_JAR}" \
    "${TOTAL_LENGTH}" \
    "${BAC_COUNT_TABLE}" \
    "${VIR_COUNT_TABLE}" \
    "${TOP_COUNT_TABLE}"
}

# Run the pipeline steps in order and print the time before every step.
#
# Args:
#     $@: The command-line options.
main() {
  parse_args "$@"
  validate_inputs
  init_project_dir

  log_time
  run_pore_conversion

  log_time
  run_trimming

  log_time
  run_fast_detection

  log_time
  run_alignment

  log_time
  run_bacterial_detection

  log_time
  run_viral_detection

  log_time
  run_result_ui

  log_time
}

main "$@"