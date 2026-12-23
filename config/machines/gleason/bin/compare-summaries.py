#!/usr/bin/env python3
"""
compare_files.py

Usage:
    python compare_files.py FILE1 FILE2

Reads two files with key=value lines, then reports:
  - Keys only in the first file
  - Keys only in the second file
  - Keys present in both files but with different values
"""

import sys
from pathlib import Path


def parse_file(path):
    """Parse a simple key=value file into a dict."""
    data = {}

    for line in Path(path).read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue  # Skip empty lines and comments

        if "=" in line:
            key, val = line.split("=", 1)
            data[key] = val

    return data


def main():
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} FILE1 FILE2")
        sys.exit(1)

    file1, file2 = sys.argv[1], sys.argv[2]
    data1 = parse_file(file1)
    data2 = parse_file(file2)

    keys1, keys2 = set(data1), set(data2)
    only1 = keys1 - keys2
    only2 = keys2 - keys1
    common = keys1 & keys2
    mismatched = [k for k in common if data1[k] != data2[k]]

    if only1:
        print(f"Keys only in {file1}:")
        for k in sorted(only1):
            print(f"  {k} = {data1[k]}")

    if only2:
        print(f"Keys only in {file2}:")
        for k in sorted(only2):
            print(f"  {k} = {data2[k]}")

    if mismatched:
        print("Keys with mismatched values:")
        for k in sorted(mismatched):
            print(f"  {k}: {data1[k]} != {data2[k]}")

    if not (only1 or only2 or mismatched):
        print("All keys and values match.")


if __name__ == "__main__":
    main()
