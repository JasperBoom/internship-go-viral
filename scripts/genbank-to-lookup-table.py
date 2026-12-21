#!/usr/bin/env python3
# Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.

"""
Convert a GenBank flat file (GBFF) into the organism lookup table that the
GO-VIRAL pipeline uses to name its viral BLAST hits.

Usage:
    python3 genbank-to-lookup-table.py [--input-file FILE] [--output-file FILE]

Input:
    A GenBank GBFF file, by default data/viral.1.genomic.gbff.

Output:
    A tab-separated table with one line per record: the LOCUS name
    (accession), the organism name and the taxonomic lineage. The default
    output is data/organismLookupTable; its folder must already exist.

Requirements:
    Python 3.15 or newer; only the Python standard library.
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
    Parse the command-line arguments.

    Returns:
        The parsed arguments, with input_file and output_file.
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
    Write one lookup table line, unless the record has no accession.

    Args:
        outfile: The open lookup table.
        accession: The LOCUS name of the record.
        organism: The organism name from the ORGANISM line.
        taxonomy_parts: The lineage lines below the ORGANISM line. They are
            joined with spaces.
    """
    if not accession:
        return

    taxonomy = " ".join(
        part.strip() for part in taxonomy_parts if part.strip()
    )
    outfile.write(f"{accession}\t{organism}\t{taxonomy}\n")


def convert_gbff_to_lookup(input_path: Path, output_path: Path) -> None:
    """
    Read a GBFF file and write one lookup table line per record.

    The lineage is read from the lines between ORGANISM and the first
    REFERENCE line of a record.

    Args:
        input_path: The GBFF file to read.
        output_path: The lookup table to write.
    """
    accession = ""
    organism = ""
    taxonomy_parts: list[str] = []
    read_phylogeny = False

    with (
        input_path.open("r", encoding="utf-8") as infile,
        output_path.open("w", encoding="utf-8") as outfile,
    ):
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
    Parse the arguments and convert the GBFF file.
    """
    args = parse_args()
    convert_gbff_to_lookup(Path(args.input_file), Path(args.output_file))


if __name__ == "__main__":
    main()
