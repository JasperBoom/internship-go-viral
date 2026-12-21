# Internship GO-VIRAL CHANGELOG
## [Unreleased]
### Development build
#### Added
- Isolated `GOViralPipeline` files from GitLab.
- A Makefile with some helpful commands.
- An env file for the Makefile variables.
- A TODO list.
- A README for the `scripts/` folder.
- A table of contents in the root README linking to all active Markdown files.
- A standard licence notice in `.env-dev`.
- `Makefile.common` targets for help, Docker listings, Black formatting, and
  Python cache cleanup.
- A cartoon logo in `img/internship-go-viral.png`, shown below the root README
  title.
- A README for the `img/` folder.

#### Changed
- Updated the licence information.
- Reworked `start-pipeline.sh` to be more user-friendly.
- Switched from Sun Grid Engine to SLURM for job scheduling.
- Reworked the Python scripts to be more modular and easier to read.
- Deleted the old `.idea` folder.
- Major rework of the repository structure and files.
- Moved the scripts from `temp/` to `scripts/` and renamed them to
  `start-pipeline.sh`, `pipeline.sh`, `genbank-to-lookup-table.py`, and
  `make-output-file.py`.
- Moved the original Java applications from `temp/` to `archive/`.
- Replaced the Dutch README in `temp/` with an English description in the
  root README, and removed the author and citation sections.
- Replaced the AGPL-3.0 licence with a proprietary licence.
- Updated the licence years to 2016-2026, clarified ownership, excluded
  third-party materials, and changed the contact address to `contact@boom.frl`.
- Replaced full licence blocks with one-line notices referring to
  `LICENSE.md`. Markdown files show the notice below a separator line.
- Wrapped the active documentation, scripts, and config files at 79
  characters.
- Fixed the usage example in `pipeline.sh`; it now shows the `sbatch`
  command, as `start-pipeline.sh` does not take these options.
- Proofread the active documentation and script text for British English.
- Clarified how to run the launcher with Bash from the repository root.
- Simplified the main Makefile to load `.env` and import `Makefile.common`,
  removing duplicated helpers and the old `version` target.
- Moved the environment values to `.env-dev`, with `.env` as a relative
  symlink, and removed `VERSION`.
- Updated the Black formatter settings and their comments in `.env-dev`.
- Rewrote the README files in a neutral, factual tone, described the
  `archive/` folder in the root README, and documented every script with a
  header and function descriptions.
- Raised the stated minimum Python version of the Python helpers from 3.7 to
  3.15. Moved the Black target version (`BLACK_PYTHON_VERSION`, now
  `py315`) from `Makefile.common` to `.env-dev`, updated the pinned Black
  image to 26.12.0, and let Black wrap the two file handles in
  `genbank-to-lookup-table.py` in a parenthesised `with` statement.

#### Notes
- The `archive/` folder contains the original Java applications, which are
  kept unchanged. A Django application will replace them; see
  [TODO.md](TODO.md).

--------------------

Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.