#!/bin/sh

set -eu

# Load shared logging and command execution helpers.
. ./scripts/lib/common.sh

# Use the selected Python interpreter.
PYTHON="${PYTHON:-python3}"

# Validate POSIX shell syntax without executing the scripts.
for file in scripts/*.sh scripts/lib/*.sh scripts/probes/*.sh tests/*.sh; do
    run "Check $file" sh -n "$file"
done

# Validate Python syntax without executing the probes.
for file in scripts/probes/*.py; do
    run "Check $file" "$PYTHON" -m py_compile "$file"
done
