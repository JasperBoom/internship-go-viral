#!/usr/bin/env python3
# Copyright (C) 2025 Jasper Boom. All rights reserved.
#
# Proprietary and confidential. Unauthorized use, copying, modification,
# distribution, reverse engineering, disclosure, or creation of derivative
# works is strictly prohibited without prior written permission from
# Jasper Boom.

"""
Convert a GenBank GBFF file into an accession lookup table.

Output format (tab-separated):
  accession<TAB>organism_name<TAB>taxonomy
"""

from __future__ import annotations

import argparse
import re
from pathlib import Path
from typing import TextIO

LOCUS_RE = re.compile(r"^LOCUS\s+(\S+)")
ORGANISM_RE = re.compile(r"^\s+ORGANISM\s+(.*)")


def parse_args() -> argparse.Namespace:
    """
    Parse command-line arguments.
    """
    parser = argparse.ArgumentParser(
        description="Convert GenBank GBFF to organism lookup table."
    )
    parser.add_argument(
        "--input-file",
        default="data/viral.1.genomic.gbff",
        help="Path to input GBFF file.",
    )
    parser.add_argument(
        "--output-file",
        default="data/organismLookupTable",
        help="Path to output lookup table.",
    )
    return parser.parse_args()


def write_record(
    outfile: TextIO,
    accession: str,
    organism: str,
    taxonomy_parts: list[str],
) -> None:
    """
    Write one parsed record if an accession is available.
    """
    if not accession:
        return

    taxonomy = " ".join(
        part.strip() for part in taxonomy_parts if part.strip()
    )
    outfile.write(f"{accession}\t{organism}\t{taxonomy}\n")


def convert_gbff_to_lookup(input_path: Path, output_path: Path) -> None:
    """
    Read GBFF and write lookup table rows.
    """
    accession = ""
    organism = ""
    taxonomy_parts: list[str] = []
    read_phylogeny = False

    with input_path.open("r", encoding="utf-8") as infile, output_path.open(
        "w", encoding="utf-8"
    ) as outfile:
        for line in infile:
            # New record starts: flush previous record first.
            if line.startswith("LOCUS"):
                write_record(outfile, accession, organism, taxonomy_parts)

                accession_match = LOCUS_RE.match(line)
                accession = accession_match.group(1) if accession_match else ""
                organism = ""
                taxonomy_parts = []
                read_phylogeny = False
                continue

            # Taxonomy block ends when references begin.
            if line.startswith("REFERENCE"):
                read_phylogeny = False
                continue

            # Organism line begins taxonomy capture.
            organism_match = ORGANISM_RE.match(line)
            if organism_match:
                organism = organism_match.group(1).strip()
                read_phylogeny = True
                continue

            # Collect taxonomy lines while enabled.
            if read_phylogeny:
                stripped = line.strip()
                if stripped:
                    taxonomy_parts.append(stripped)

        # Flush final record at end-of-file.
        write_record(outfile, accession, organism, taxonomy_parts)


def main() -> None:
    """
    Program entry point.
    """
    args = parse_args()
    convert_gbff_to_lookup(Path(args.input_file), Path(args.output_file))


if __name__ == "__main__":
    main()
