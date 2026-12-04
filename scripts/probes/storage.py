#!/usr/bin/env python3

import argparse
import json
import os
import shutil
from pathlib import Path


def inspect_storage(path: Path) -> dict:
    if not path.is_absolute():
        raise ValueError("Storage path must be absolute")

    path = path.resolve()

    while not path.exists():
        path = path.parent

    if not path.is_dir():
        raise ValueError("Storage path must be a directory")

    return {
        "storage_parent": str(path),
        "host_free": shutil.disk_usage("/").free,
        "lab_free": shutil.disk_usage(path).free,
        "shared_filesystem": (
            os.stat("/").st_dev == os.stat(path).st_dev
        ),
    }

# format output
def format_bytes(size: int) -> str:
    units = ("B", "KB", "MB", "GB", "TB", "PB")
    value = float(size)

    for unit in units:
        if value < 1000 or unit == units[-1]:
            return f"{value:.1f} {unit}"
        value /= 1000

    return f"{value:.1f} PB"

def main():
    parser = argparse.ArgumentParser(
        description="Inspect available lab storage"
    )
    parser.add_argument("path", type=Path)
    parser.add_argument(
        "--format",
        choices=("json", "text"),
        default="json",
        help="Output format (default: json)",
    )
    parser.add_argument(
        "--pretty",
        action="store_true",
        help="Pretty-print JSON output",
    )
    args = parser.parse_args()

    try:
        result = inspect_storage(args.path)
    except (OSError, ValueError) as exc:
        parser.exit(1, f"ERROR: {exc}\n")

    if args.format == "text":
        print(f"Storage directory: {result['storage_parent']}")
        print(f"Host free space:   {format_bytes(result['host_free'])}")
        print(f"Lab free space:    {format_bytes(result['lab_free'])}")
        print(
            "Shared filesystem: "
            f"{'yes' if result['shared_filesystem'] else 'no'}"
        )
    else:
        print(json.dumps(result, indent=2 if args.pretty else None))

if __name__ == "__main__":
    main()
