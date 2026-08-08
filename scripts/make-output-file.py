#!/usr/bin/env python3
# Copyright (C) 2025 Jasper Boom. All rights reserved.
#
# Proprietary and confidential. Unauthorized use, copying, modification,
# distribution, reverse engineering, disclosure, or creation of derivative
# works is strictly prohibited without prior written permission from
# Jasper Boom.

"""
Create grouped JSON output from a sorted viral hit file.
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
    Parse command-line arguments.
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
    Load accession lookup table.

    Expected tab-separated columns:
    0: accession
    1: virus name
    2: taxonomy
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
    Group consecutive lines by accession from column index 1.

    The input is assumed to be pre-sorted by accession.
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
    Build the output payload for one accession group.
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
    Entry point.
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
