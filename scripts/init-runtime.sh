#!/bin/sh

set -eu

# Load shared logging, error-handling, and command-running helpers.
. ./scripts/lib/common.sh

main() {
    runtime=.runtime/outer
    credentials="$runtime/credentials"

    # Restrict permissions on newly created files by default.
    umask 077

    # Keep runtime data accessible only to the current user.
    mkdir -p "$runtime"
    chmod 700 "$runtime"

    # Preserve existing credentials rather than replacing keys or passwords
    # that may already be in use.
    if [ -e "$credentials" ] || [ -L "$credentials" ]; then
        # Reject symlinks and anything other than a real credentials directory.
        [ -d "$credentials" ] && [ ! -L "$credentials" ] ||
            die "Invalid credentials directory."

        # Require every expected credential to be a non-empty regular file,
        # not a symlink.
        for name in id_ed25519 id_ed25519.pub \
            recovery.password recovery.hash; do
            [ -f "$credentials/$name" ] &&
            [ ! -L "$credentials/$name" ] &&
            [ -s "$credentials/$name" ] ||
                die "Incomplete runtime credentials. Inspect before recovery."
        done

        # Reapply restrictive permissions to the directory and sensitive files.
        chmod 700 "$credentials"
        chmod 600 "$credentials/id_ed25519" \
            "$credentials/recovery.password" \
            "$credentials/recovery.hash"

        log SKIP "Existing runtime credentials preserved"
        return 0
    fi

    # Do not create replacement credentials if Terraform state exists:
    # that state may refer to resources using the missing credentials.
    if [ -e "$runtime/terraform.tfstate" ] ||
       [ -e "$runtime/terraform.tfstate.backup" ]; then
        die "State exists but credentials are missing."
    fi

    # Build credentials in a private temporary directory before installing
    # them as a complete directory.
    tmp=$(mktemp -d "$runtime/.credentials.XXXXXX")

    # Remove incomplete credentials if the script exits or is interrupted.
    trap 'rm -rf "$tmp"' 0
    trap 'exit 130' INT
    trap 'exit 143' TERM

    # Generate an unencrypted Ed25519 key for automated SSH access.
    run "Generate outer SSH key" \
        ssh-keygen -q -t ed25519 -N '' \
        -C prometheus-outer \
        -f "$tmp/id_ed25519"

    # Create a random recovery password and its SHA-512 crypt hash.
    # The plaintext password is stored locally, so keep it tightly protected.
    log RUN "Generate serial recovery credentials"

    openssl rand -hex 16 > "$tmp/recovery.password"

    openssl passwd -6 -stdin \
        < "$tmp/recovery.password" \
        > "$tmp/recovery.hash"

    # Restrict access to the private key and recovery credential files.
    chmod 600 "$tmp/id_ed25519" \
        "$tmp/recovery.password" \
        "$tmp/recovery.hash"

    # Install the completed directory in one move so partial credentials
    # are not left at the final path.
    mv -T "$tmp" "$credentials"

    log OK "Runtime credentials initialized"
}

main "$@"
