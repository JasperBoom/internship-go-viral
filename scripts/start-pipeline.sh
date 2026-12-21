#!/usr/bin/bash
# Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.

# Ask for two paired-end read files and a project name, and submit
# pipeline.sh to SLURM for the GO-VIRAL project.
#
# Usage:
#     bash start-pipeline.sh [-h]
#
# Input:
#     Interactive prompts for the two read files (paths relative to the
#     working directory) and a project name of letters and digits only.
#
# Output:
#     Prints the files in the working directory and submits pipeline.sh
#     with sbatch. See pipeline.sh for the results it writes.
#
# Requirements:
#     Bash, SLURM (sbatch) and pipeline.sh in the same folder as this
#     script.

#SBATCH --job-name=ngs-viral-pipeline
#SBATCH --cpus-per-task=8
#SBATCH --mem=2G
#SBATCH --chdir=.
#SBATCH --output=slurm-%x-%j.out
#SBATCH --error=slurm-%x-%j.err
#SBATCH --mail-type=END
#SBATCH --partition=all

# Exit on errors, undefined variables, and failed pipes.
set -euo pipefail

# Constant: script submitted to the scheduler.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIPELINE_SCRIPT="${SCRIPT_DIR}/pipeline.sh"

# Print the help text.
print_help() {
  echo
  echo "start-pipeline.sh checks the working directory files before running"
  echo "the pipeline. It then calls ${PIPELINE_SCRIPT}."
  echo
  echo "Usage:"
  echo "To start the pipeline, you only need to run start-pipeline.sh."
  echo
  echo "Example:"
  echo "bash start-pipeline.sh"
  echo
}

# List the files in the working directory, so the read files can be
# chosen from them.
show_workdir_files() {
  echo
  echo "The following files are in the working directory:"
  echo
  ls -l
  echo
}

# Ask for the two read files and the project name, and store them in
# input_file_one, input_file_two and project_name. Stop if a file does not
# exist or the name has characters other than letters and digits.
prompt_for_inputs() {
  # Ask for paired-end input file names.
  echo -n "Name of file 1/2 of paired-end reads: "
  read -r input_file_one

  echo -n "Name of file 2/2 of paired-end reads: "
  read -r input_file_two

  # Validate that both input files exist.
  if [[ ! -e "${input_file_one}" || ! -e "${input_file_two}" ]]; then
    echo "One of the specified files does not exist."
    exit 1
  fi

  # Ask for project name.
  echo -n "What is the project name? "
  read -r project_name

  # Allow only alphanumeric project names.
  if [[ ! "${project_name}" =~ ^[a-zA-Z0-9]+$ ]]; then
    echo "Only a-zA-Z0-9 characters are allowed."
    exit 1
  fi
}

# Stop if pipeline.sh is missing or sbatch is not available.
check_requirements() {
  # Ensure required pipeline script exists.
  if [[ ! -f "${PIPELINE_SCRIPT}" ]]; then
    echo "${PIPELINE_SCRIPT} does not exist."
    echo "The start script is interrupted."
    exit 1
  fi

  # Ensure sbatch is available in PATH.
  if ! command -v sbatch >/dev/null 2>&1; then
    echo "sbatch is not available on this system."
    exit 1
  fi
}

# Submit pipeline.sh to SLURM with the read files and project name.
submit_pipeline_job() {
  sbatch \
    --export=ALL \
    "${PIPELINE_SCRIPT}" \
      -f1 "${input_file_one}" \
      -f2 "${input_file_two}" \
      -n "${project_name}"
}

# Print the help for -h, --h, -help or --help; otherwise list the files,
# ask for the input, check the requirements and submit the job.
#
# Args:
#     $1: An optional help option.
main() {
  # Handle help options.
  case "${1:-}" in
    --h|--help|-h|-help)
      print_help
      exit 0
      ;;
  esac

  show_workdir_files
  prompt_for_inputs
  check_requirements
  submit_pipeline_job
}

# Entrypoint: pass all CLI args to main.
main "$@"