#!/bin/sh

set -eu

# Load shared logging and fatal-error handling.
. ./scripts/lib/common.sh

# Run a virsh command against the system-wide libvirt instance.
virsh_system() {
    virsh -c qemu:///system "$@"
}

# Show domain details and, when it is active, look up its leased IP address.
domain_status() {
    virsh_system dominfo "$1"

    # Use a fixed locale so the state values match the case patterns below.
    state=$(LC_ALL=C virsh_system domstate "$1")

    case "$state" in
        running|blocked)
            virsh_system domifaddr "$1" --source lease
            ;;
        *)
            log SKIP "Interface discovery: domain is $state"
            ;;
    esac
}

main() {
    # Accept only the supported status and console operations.
    case "${1:-}" in
        status|console) ;;
        *) die "Usage: $0 {status|console}" ;;
    esac

    # Read the managed domain name from the outer infrastructure configuration.
    name=$(sh scripts/tofu-outer.sh output -raw hypervisor_name)
    [ -n "$name" ] || die "Hypervisor name unavailable."

    case "$1" in
        status)
            domain_status "$name"
            ;;
        console)
            # Replace this script with virsh so console signals and exit status
            # are handled directly by the console client.
            exec virsh -c qemu:///system console "$name"
            ;;
    esac
}

main "$@"
