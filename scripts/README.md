# Internship GO-VIRAL scripts
[start-pipeline.sh](start-pipeline.sh) asks for two paired-end read files
and a project name, and submits [pipeline.sh](pipeline.sh) to SLURM with
`sbatch`. The pipeline trims the reads with Trimmomatic, searches them
against a top 20 viral BLAST database, removes human reads by aligning them
to hg38 with Bowtie2, and searches the remaining reads against a bacterial
(SILVA) and a full viral BLAST database. `bash pipeline.sh -h` lists its
options, such as `-pd` for nanopore data and the options that skip steps.

The two Python scripts are standalone helpers; the pipeline does not call
them. [genbank-to-lookup-table.py](genbank-to-lookup-table.py) converts a
GenBank GBFF file into the organism lookup table, and
[make-output-file.py](make-output-file.py) prints the hits of a sorted viral
BLAST table as one JSON record per accession.

## Requirements And Paths
- The launcher requires Bash and SLURM's `sbatch` command.
- The analysis uses BLAST+, Java, Trimmomatic 0.32 and Bowtie2, plus
  `poretools` for nanopore input. Tool paths and reference paths are set at
  the top of [pipeline.sh](pipeline.sh), not in the root environment file.
- Relative paths are resolved from the working directory. The defaults
  include `indexes/hg38`, `databases/viral/`, `databases/bacterie/` and
  `PipelineResults.jar`. The reference data and indexes are not part of
  this repository; a build of `PipelineResults.jar` is in
  [archive/](../archive/).
- The pipeline writes its results to a folder named after the project, and
  the count tables `topCountTable.txt`, `bacCountTable.txt` and
  `virCountTable.txt` to the working directory.
- The Python helpers require Python 3.15 or newer and only use the standard
  library. `genbank-to-lookup-table.py` takes `--input-file` and
  `--output-file`; `make-output-file.py` takes `--input-file` and
  `--lookup-table` and prints to standard output. Their default lookup-table
  paths differ: the converter writes `data/organismLookupTable`, while the
  JSON helper and the pipeline read `databases/viral/organismLookupTable`.
  Pass explicit paths when using them together, and create the output
  folder beforehand.

--------------------

Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.