#!/usr/bin/bash
# Copyright (C) 2025 Jasper Boom. All rights reserved.
#
# Proprietary and confidential. Unauthorized use, copying, modification,
# distribution, reverse engineering, disclosure, or creation of derivative
# works is strictly prohibited without prior written permission from
# Jasper Boom.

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

print_help() {
  # Show usage/help text and exit successfully.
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

show_workdir_files() {
  # Display files in the current working directory for user context.
  echo
  echo "The following files are in the working directory:"
  echo
  ls -l
  echo
}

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

submit_pipeline_job() {
  # Submit the pipeline with user-provided arguments.
  sbatch \
    --export=ALL \
    "${PIPELINE_SCRIPT}" \
      -f1 "${input_file_one}" \
      -f2 "${input_file_two}" \
      -n "${project_name}"
}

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