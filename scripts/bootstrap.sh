#!/bin/sh

set -eu

# Allow callers to select a Python executable, for example:
# PYTHON=/usr/bin/python3.12 ./scripts/bootstrap.sh
PYTHON="${PYTHON:-python3}"

# Load shared logging, error-handling, and privilege-escalation helpers.
# Bootstrap must be run from the repository root so this relative path works.
[ -r ./scripts/lib/common.sh ] || {
    printf '[ERROR] Run bootstrap from repository root.\n' >&2
    exit 1
}

. ./scripts/lib/common.sh

# Check that the selected Python has the modules needed to create a venv
# and install pip into it.
python_ready() {
    "$PYTHON" -c 'import venv, ensurepip' >/dev/null 2>&1
}

main() {
    # Check for the project files this script needs before changing the system.
    [ -f requirements.txt ] &&
    [ -f ansible/requirements.yml ] ||
        die "Run bootstrap from repository root."

    # Install system prerequisites only when the selected Python is not ready.
    # APT installation is supported only for the default python3 executable.
    if ! python_ready; then
        [ "$PYTHON" = python3 ] &&
        command -v apt-get >/dev/null 2>&1 ||
            die "Install Python with venv and ensurepip support."

        run "Refresh APT package index" \
            as_root apt-get update

        run "Install system prerequisites" \
            as_root env DEBIAN_FRONTEND=noninteractive \
            apt-get install -y --no-install-recommends \
            python3 python3-venv

        python_ready || die "Python prerequisites unavailable."
    fi

    # Create a project-local environment if no file, directory, or symlink
    # named .venv exists. Existing environments are preserved.
    if [ ! -e .venv ] && [ ! -L .venv ]; then
        run "Create Python virtual environment" \
            "$PYTHON" -m venv .venv
    else
        log SKIP "Virtual environment already exists"
    fi

    # Refuse to use an existing environment that does not have working pip.
    # Remove or repair it explicitly with the project's clean-bootstrap target.
    .venv/bin/python -m pip --version >/dev/null 2>&1 ||
        die "Invalid virtual environment. Run make clean-bootstrap."

    # Install or reconcile the project's Python dependencies.
    run "Install Python dependencies" \
        .venv/bin/python -m pip install \
        --no-input \
        --disable-pip-version-check \
        -r requirements.txt

    # Install or reconcile Ansible collections in the project-local directory.
    run "Install Ansible collections" \
        .venv/bin/ansible-galaxy collection install \
        -r ansible/requirements.yml \
        -p .ansible/collections

    # Check for incompatible installed Python package requirements.
    run "Verify Python dependencies" \
        .venv/bin/python -m pip check

    # Print the installed Ansible version as a final runtime check.
    .venv/bin/ansible --version

    log OK "Bootstrap complete"
}

main "$@"
