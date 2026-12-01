# Internship GO-VIRAL scripts
This folder contains the operational scripts that drive and support the
GO-VIRAL workflow. The main execution path starts with `start-pipeline.sh`,
which collects user input and submits the run to SLURM, and continues in
`pipeline.sh`, where the analysis stages are executed. Together, these
scripts form the runnable backbone of the pipeline in an HPC environment.

In addition to orchestration, this folder includes helper utilities for
preparing and transforming reference and result data.
`genbank-to-lookup-table.py` converts GenBank data into a lookup table used
by downstream steps, while `make-output-file.py` structures output data for
reporting and interpretation. Both Python helpers are standalone utilities;
`pipeline.sh` does not call them automatically.

## Requirements And Paths
- The launcher requires Bash and SLURM's `sbatch` command.
- The analysis uses BLAST+, Java, Trimmomatic and Bowtie2, plus `poretools`
  for nanopore input. Tool paths and reference paths are set in
  [pipeline.sh](pipeline.sh), not in the root environment file.
- Relative paths are resolved from the working directory. The defaults
  include `indexes/hg38`, `databases/viral/`, `databases/bacterie/`, and
  `PipelineResults.jar`. The reference data and indexes are not supplied by
  this repository.
- The Python helpers require Python 3. Use their `--help` options to see
  their input and output arguments. Their default lookup-table paths differ:
  the converter writes `data/organismLookupTable`, while the JSON helper
  reads `databases/viral/organismLookupTable`. Pass explicit paths when
  using them together, and create output directories beforehand.

--------------------

Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.