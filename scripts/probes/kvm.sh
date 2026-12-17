#!/bin/sh

set -eu

# Verify the KVM device exists.
if [ ! -c /dev/kvm ]; then
    echo "[ERROR] KVM device unavailable" >&2
    exit 1
fi

# Verify the current user can access KVM.
if [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then
    echo "[ERROR] Insufficient KVM permissions" >&2
    exit 1
fi

echo "[OK] KVM device accessible"

# Check nested virtualization for Intel and AMD.
nested_enabled=false

for path in \
    /sys/module/kvm_intel/parameters/nested \
    /sys/module/kvm_amd/parameters/nested
do
    if [ -r "$path" ]; then
        case "$(cat "$path")" in
            1|Y|y)
                nested_enabled=true
                break
                ;;
        esac
    fi
done

if [ "$nested_enabled" = false ]; then
    echo "[ERROR] Nested virtualization is not enabled" >&2
    exit 1
fi

echo "[OK] Nested virtualization enabled"

# Verify system libvirt connectivity.
virsh --connect qemu:///system list

echo "[OK] System libvirt accessible"
