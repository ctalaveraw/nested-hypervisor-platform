# Print a consistently formatted status message to stderr.
# Run in a subshell so the function's variables do not affect the caller.
log() (
    level=$1
    shift
    printf '[%s] %s\n' "$level" "$*" >&2
)

# Report a fatal error and terminate the current shell with status 1.
die() {
    log ERROR "$*"
    exit 1
}

# Run a command with root privileges when needed.
# sudo -n uses the existing sudo policy without prompting for a password.
as_root() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    else
        sudo -n "$@"
    fi
}

# Run a command with consistent status logging and configurable output.
# The subshell keeps local variables and traps from affecting the caller.
run() (
    label=$1
    shift

    log RUN "$label"

    # In verbose mode, send command output directly to the caller.
    # Preserve the command's exit status if it fails.
    if [ "${VERBOSE:-0}" = 1 ]; then
        if "$@"; then
            log OK "$label"
        else
            rc=$?
            log ERROR "$label (exit $rc)"
            exit "$rc"
        fi

        exit 0
    fi

    # In quiet mode, capture output in a private temporary file so successful
    # command output can be suppressed and failure output can be shown.
    output=$(umask 077; mktemp "${TMPDIR:-/tmp}/lab-run.XXXXXX") ||
        die "Cannot create temporary output file."

    # Remove the captured output on normal exit or when a signal is received.
    trap 'rm -f "$output" || :' 0
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM

    if "$@" >"$output" 2>&1; then
        # Successful command output stays hidden in quiet mode.
        log OK "$label"
    else
        # On failure, report the command's status and print its captured output.
        rc=$?
        log ERROR "$label (exit $rc)"
        cat "$output" >&2 || :
        exit "$rc"
    fi
)
