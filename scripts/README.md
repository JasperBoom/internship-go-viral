# Internship GO-VIRAL scripts
[start-pipeline.sh](start-pipeline.sh) collects user input and submits
[pipeline.sh](pipeline.sh) to SLURM. Two standalone Python utilities handle
data conversion: [genbank-to-lookup-table.py](genbank-to-lookup-table.py)
builds a lookup table, and [make-output-file.py](make-output-file.py)
formats results as JSON. The pipeline does not invoke either helper.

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