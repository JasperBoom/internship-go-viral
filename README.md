# Internship GO-VIRAL
<img src="./img/internship-go-viral.png" alt="Internship GO-VIRAL logo"
     width="300">

This repository contains the GO-VIRAL pipeline, a group project from the
HBO bioinformatics course. The pipeline identifies viruses in human
sequencing samples. Bash scripts submit the analysis to SLURM and run
Trimmomatic, Bowtie2 and BLAST+ on the reads.

Once the required tools and reference data are available, run the launcher
from the repository root:
```bash
bash scripts/start-pipeline.sh
```
[scripts/README.md](scripts/README.md) lists the analysis steps, tools,
reference paths and outputs.

The `archive/` folder contains the original JavaFX applications of the
project group, with Dutch comments, kept as they were. `PipelineLauncher`
is a window for selecting the read files and submitting the old
`NGSViralPipeline.sh` with `qsub` (Sun Grid Engine). `PipelineResults`
shows the top 20 viral, full viral and full bacterial count tables;
[pipeline.sh](scripts/pipeline.sh) still starts `PipelineResults.jar` at the
end of a run. Each application folder is an IntelliJ IDEA project with its
sources, compiled classes and JAR build, and copies of both JAR files are in
`archive/` itself. [TODO.md](TODO.md) lists the planned Django replacement.

## Table Of Contents
- [CHANGELOG.md](CHANGELOG.md)
- [LICENSE.md](LICENSE.md)
- [TODO.md](TODO.md)
- img/
  - [README.md](img/README.md)
- scripts/
  - [README.md](scripts/README.md)

--------------------

Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.