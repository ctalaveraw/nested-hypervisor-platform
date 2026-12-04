#!/bin/sh

set -eu

# Load the shared shell helpers being tested.
. ./scripts/lib/common.sh

# Use a dedicated temporary directory and remove it when the script exits.
TMPDIR=$(mktemp -d)
export TMPDIR
trap 'rm -rf "$TMPDIR"' 0

# In quiet mode, successful commands should hide their output but still
# report that they completed successfully.
output=$(VERBOSE=0 run success sh -c 'echo hidden' 2>&1)

case "$output" in
    *'[OK] success'*) ;;
    *) die 'Missing success status' ;;
esac

case "$output" in
    *hidden*) die 'Quiet mode leaked output' ;;
esac

# In quiet mode, failed commands should show diagnostics and preserve
# the command's original exit status.
if output=$(VERBOSE=0 run failure \
    sh -c 'echo diagnostic >&2; exit 7' 2>&1); then
    die 'Expected command failure'
else
    [ "$?" -eq 7 ] || die 'Exit status was not preserved'
fi

case "$output" in
    *diagnostic*) ;;
    *) die 'Missing failure output' ;;
esac

# In verbose mode, successful commands should show their output.
output=$(VERBOSE=1 run verbose sh -c 'echo visible' 2>&1)

case "$output" in
    *visible*) ;;
    *) die 'Verbose output missing' ;;
esac

# In verbose mode, failed commands should still preserve their exit status.
if output=$(VERBOSE=1 run failure sh -c 'exit 9' 2>&1); then
    die 'Expected verbose command failure'
else
    [ "$?" -eq 9 ] || die 'Verbose exit status was not preserved'
fi

# Confirm that die() prints an error and exits with status 1.
if output=$(die 'fatal test' 2>&1); then
    exit 1
else
    [ "$?" -eq 1 ] || exit 1
fi

case "$output" in
    *'[ERROR] fatal test'*) ;;
    *) exit 1 ;;
esac

# Confirm that the temporary directory is empty before the exit trap removes it.
[ -z "$(ls -A "$TMPDIR")" ] ||
    die 'Temporary output was not cleaned up'

log OK 'Shell helper tests passed'
