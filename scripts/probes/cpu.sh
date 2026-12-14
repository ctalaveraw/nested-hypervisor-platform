#!/bin/sh

set -eu

# Check whether Intel or AMD virtualization extensions are exposed.
if grep -Eq '^flags[[:space:]]*:.*[[:space:]](vmx|svm)([[:space:]]|$)' /proc/cpuinfo; then
    echo "[OK] Hardware virtualization extensions available"
else
    echo "[ERROR] Hardware virtualization extensions unavailable" >&2
    echo "Check firmware or parent hypervisor configuration." >&2
    exit 1
fi
