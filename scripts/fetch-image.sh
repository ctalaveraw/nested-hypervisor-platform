#!/bin/sh

set -eu

# Load shared logging, error-handling, and command-running helpers.
. ./scripts/lib/common.sh

main() {
    # The manifest pins the Ubuntu release, image filename, and expected hash.
    manifest=infrastructure/outer/image.json
    keyring=/usr/share/keyrings/ubuntu-cloudimage-keyring.gpg

    release=$(jq -er '.release' "$manifest")
    filename=$(jq -er '.filename' "$manifest")
    checksum=$(jq -er '.sha256' "$manifest")

    # Build the release download URL and local cache paths from the manifest.
    base_url="https://cloud-images.ubuntu.com/releases/noble/release-$release"
    cache=".runtime/images/$release"
    image="$cache/$filename"

    # Restrict permissions on the cache directory and downloaded files.
    umask 077
    mkdir -p "$cache"

    # Reuse a cached image only after checking it against the pinned checksum.
    if [ -f "$image" ]; then
        printf '%s  %s\n' "$checksum" "$image" |
            sha256sum -c -

        log SKIP "Verified image already cached"
        return 0
    fi

    # The keyring is required to authenticate Canonical's checksum manifest.
    [ -r "$keyring" ] ||
        die "Ubuntu cloud image signing keyring is unavailable."

    # Download into a temporary directory within the cache filesystem.
    # This allows the verified image to be moved into place atomically.
    tmp=$(mktemp -d "$cache/.download.XXXXXX")

    # Clean up temporary downloads on exit, including after termination signals.
    trap 'rm -rf "$tmp"' 0
    trap 'exit 130' INT
    trap 'exit 143' TERM

    # Fetch both the checksum list and its detached signature.
    run "Download checksum manifest" \
        curl -fsSL "$base_url/SHA256SUMS" \
        -o "$tmp/SHA256SUMS"

    run "Download manifest signature" \
        curl -fsSL "$base_url/SHA256SUMS.gpg" \
        -o "$tmp/SHA256SUMS.gpg"

    # Verify that the checksum list was signed by a key in the Ubuntu keyring.
    run "Verify Canonical signature" \
        gpgv --keyring "$keyring" \
        "$tmp/SHA256SUMS.gpg" "$tmp/SHA256SUMS"

    # Require the authenticated checksum list to contain the exact pinned
    # checksum and filename from the local manifest.
    grep -Fxq "$checksum *$filename" "$tmp/SHA256SUMS" ||
        die "Signed manifest does not match the image pin."

    # Download the image, then independently check it against the pinned hash.
    run "Download Ubuntu cloud image" \
        curl -fsSL "$base_url/$filename" \
        -o "$tmp/$filename"

    printf '%s  %s\n' "$checksum" "$tmp/$filename" |
        sha256sum -c -

    # Move the verified image into the cache. Since the temporary directory is
    # inside the cache, this normally stays on one filesystem.
    mv "$tmp/$filename" "$image"

    log OK "Ubuntu image verified and cached"
}

main "$@"
