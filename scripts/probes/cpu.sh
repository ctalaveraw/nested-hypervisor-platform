#!/bin/sh

set -eu

# Intel virtualization.
if grep -Eq '^flags[[:space:]]*:.*[[:space:]]vmx([[:space:]]|$)' /proc/cpuinfo; then
    echo kvm_intel

# AMD virtualization.
elif grep -Eq '^flags[[:space:]]*:.*[[:space:]]svm([[:space:]]|$)' /proc/cpuinfo; then
    echo kvm_amd

else
    echo "[ERROR] Hardware virtualization extensions unavailable" >&2
    echo "Check firmware or parent hypervisor configuration." >&2
    exit 1
fi
