#!/usr/bin/env python3
# Copyright 2016-2026 Jasper Boom. All rights reserved. See LICENSE.md.

"""
Group the hits of a sorted viral BLAST table by accession and print every
group as a JSON record with the virus name, family and taxonomy from the
GO-VIRAL organism lookup table.

Usage:
    python3 make-output-file.py [--input-file FILE] [--lookup-table FILE]

Input:
    --input-file: a tab-separated BLAST table (output format 6) sorted on
    the subject accession in the second column, by default tmp/outSorted.
    pipeline.sh writes this layout as ViralBlastSorted<suffix>.txt.
    --lookup-table: the table from genbank-to-lookup-table.py, by default
    databases/viral/organismLookupTable.

Output:
    One JSON line per accession on standard output:
    [[accession, virus name, family, taxonomy], [hit lines]]. The family is
    the first name in the taxonomy that ends in "viridae".

Requirements:
    Python 3.15 or newer; only the Python standard library.
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Dict, Iterator, List, Tuple

VIRIDAE_PATTERN = re.compile(r"\S*viridae", re.IGNORECASE)


def parse_args() -> argparse.Namespace:
    """
    Parse the command-line arguments.

    Returns:
        The parsed arguments, with input_file and lookup_table.
    """
    parser = argparse.ArgumentParser(
        description=(
            "Read a sorted hit file and print one JSON record per accession "
            "group."
        )
    )
    parser.add_argument(
        "--input-file",
        default="tmp/outSorted",
        help="Path to the sorted input file.",
    )
    parser.add_argument(
        "--lookup-table",
        default="databases/viral/organismLookupTable",
        help="Path to the accession lookup table.",
    )
    return parser.parse_args()


def load_lookup_table(path: Path) -> Dict[str, Tuple[str, str]]:
    """
    Read the accession lookup table.

    Empty lines and lines with fewer than three columns are skipped.

    Args:
        path: The tab-separated lookup table with the columns accession,
            virus name and taxonomy.

    Returns:
        A dictionary that maps every accession to a (virus name, taxonomy)
        tuple.
    """
    lookup: Dict[str, Tuple[str, str]] = {}

    with path.open("r", encoding="utf-8") as infile:
        for raw_line in infile:
            line = raw_line.rstrip("\n")
            if not line:
                continue

            parts = line.split("\t")
            if len(parts) < 3:
                continue

            accession = parts[0]
            virus_name = parts[1]
            taxonomy = parts[2]
            lookup[accession] = (virus_name, taxonomy)

    return lookup


def group_lines_by_accession(path: Path) -> Iterator[List[str]]:
    """
    Yield the consecutive lines that share the accession in the second
    column.

    The input must be sorted on that column. Empty lines and lines with
    fewer than two columns are skipped.

    Args:
        path: The sorted, tab-separated hit file.

    Yields:
        A list with the lines of one accession.
    """
    current_accession = ""
    current_group: List[str] = []

    with path.open("r", encoding="utf-8") as infile:
        for raw_line in infile:
            line = raw_line.rstrip("\n")
            if not line:
                continue

            fields = line.split("\t")
            if len(fields) < 2:
                continue

            accession = fields[1]

            if current_accession and accession != current_accession:
                yield current_group
                current_group = []

            current_accession = accession
            current_group.append(line)

    if current_group:
        yield current_group


def build_payload(
    virus_data: List[str],
    lookup: Dict[str, Tuple[str, str]],
) -> List[List[str] | List[str]]:
    """
    Build the JSON record for one accession group.

    Args:
        virus_data: The hit lines of one accession.
        lookup: The lookup table from load_lookup_table().

    Returns:
        A list with [accession, virus name, family, taxonomy] and the hit
        lines. Accessions that are not in the lookup table get empty names.
    """
    first_fields = virus_data[0].split("\t")
    accession = first_fields[1] if len(first_fields) > 1 else ""

    virus_name, taxonomy = lookup.get(accession, ("", ""))
    family_match = VIRIDAE_PATTERN.search(taxonomy)
    family = family_match.group(0) if family_match else ""

    virus_info = [accession, virus_name, family, taxonomy]
    return [virus_info, virus_data]


def main() -> None:
    """
    Parse the arguments and print one JSON record per accession group.
    """
    args = parse_args()
    input_path = Path(args.input_file)
    lookup_path = Path(args.lookup_table)

    lookup = load_lookup_table(lookup_path)

    for virus_group in group_lines_by_accession(input_path):
        payload = build_payload(virus_group, lookup)
        print(json.dumps(payload))


if __name__ == "__main__":
    main()
