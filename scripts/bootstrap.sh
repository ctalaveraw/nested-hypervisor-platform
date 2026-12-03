#!/bin/sh

set -eu

PYTHON="${PYTHON:-python3}"

# Error handler
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}

# Run as root
as_root() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    else
        sudo -n "$@"
    fi
}

# Python needs venv
python_ready() {
    "$PYTHON" -c 'import venv, ensurepip' >/dev/null 2>&1
}

# Must be executed in repo root
[ -f requirements.txt ] &&
[ -f ansible/requirements.yml ] ||
    die "Run bootstrap from repository root."


# Install system prerequisites only when needed
if ! python_ready; then
    [ "$PYTHON" = python3 ] &&
    command -v apt-get >/dev/null 2>&1 ||
        die "Install Python with venv and ensurepip support."

    printf '[BOOTSTRAP] Installing system prerequisites\n'

    as_root apt-get update
    as_root env DEBIAN_FRONTEND=noninteractive \
        apt-get install -y --no-install-recommends \
        python3 python3-venv ||
        die "System installation failed. Check privileges and APT."

    python_ready || die "Python prerequisites unavailable."
fi

# Create the project-local Python environment.
if [ ! -e .venv ] && [ ! -L .venv ]; then
    "$PYTHON" -m venv .venv
fi

# Never silently delete an existing environment.
.venv/bin/python -m pip --version >/dev/null 2>&1 ||
    die "Invalid virtual environment. Run make clean-bootstrap."

# Reconcile Python dependencies.
.venv/bin/python -m pip install \
    --no-input \
    --disable-pip-version-check \
    -r requirements.txt

# Reconcile Ansible dependencies.
.venv/bin/ansible-galaxy collection install \
    -r ansible/requirements.yml \
    -p .ansible/collections

# Verify the runtime.
.venv/bin/python -m pip check
.venv/bin/ansible --version
