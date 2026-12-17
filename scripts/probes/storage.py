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

    # Find the nearest existing parent directory.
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


def validate_capacity(storage, lab_gib, host_gib):
    if lab_gib < 0 or host_gib < 0:
        raise ValueError("Storage requirements cannot be negative")

    gib = 1024 ** 3
    required_lab_gib = lab_gib

    # Reserve host capacity when both locations share a filesystem.
    if storage["shared_filesystem"]:
        required_lab_gib += host_gib

    if storage["host_free"] < host_gib * gib:
        raise ValueError(
            f"Host requires {host_gib} GiB of free space"
        )

    if storage["lab_free"] < required_lab_gib * gib:
        raise ValueError(
            f"Lab storage requires {required_lab_gib} GiB of free space "
            f"at {storage['storage_parent']}"
        )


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

    parser.add_argument(
        "--check",
        nargs=2,
        type=int,
        metavar=("LAB_GIB", "HOST_GIB"),
        help="Validate minimum lab and host free space",
    )

    args = parser.parse_args()

    try:
        result = inspect_storage(args.path)

        if args.check is not None:
            validate_capacity(result, args.check[0], args.check[1])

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
