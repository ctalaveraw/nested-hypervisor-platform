#!/bin/sh

set -eu

# Load shared logging and fatal-error handling.
. ./scripts/lib/common.sh

main() {
    # Restrict permissions on newly created files and directories.
    umask 077

    # Use an absolute runtime path so it remains stable when OpenTofu changes
    # its working directory with -chdir.
    runtime="$(pwd -P)/.runtime/outer"

    # Require initialized credentials before starting OpenTofu.
    [ -d "$runtime/credentials" ] ||
        die "Run make runtime first."

    # Keep persistent provider-generated artifacts in the protected runtime
    # directory rather than in the system's shared temporary directory.
    TMPDIR="$runtime/tmp"

    mkdir -p "$TMPDIR"
    chmod 700 "$TMPDIR"

    # Use a separate short-lived directory for provider communication sockets.
    # This avoids placing sockets in the persistent artifact directory.
    socket_dir=$(mktemp -d /tmp/pl.XXXXXX)

    # Remove the temporary socket directory when the wrapper exits.
    trap 'rm -rf "$socket_dir"' 0

    # Pass both locations to OpenTofu and its provider processes.
    export TMPDIR
    export PLUGIN_UNIX_SOCKET_DIR="$socket_dir"

    # Run OpenTofu with the infrastructure directory as its working directory.
    tofu -chdir=infrastructure/outer "$@"
}

main "$@"