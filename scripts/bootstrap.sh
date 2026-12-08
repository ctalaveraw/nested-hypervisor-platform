#!/bin/sh

set -eu

# Allow callers to select a Python executable.
PYTHON="${PYTHON:-python3}"

# Load shared shell helpers.
[ -r ./scripts/lib/common.sh ] || {
    printf '[ERROR] Run bootstrap from repository root.\n' >&2
    exit 1
}

. ./scripts/lib/common.sh

# Return the Python interpreter's major and minor version.
python_series() {
    "$1" -c 'import sys; print("%d.%d" % sys.version_info[:2])'
}

# Enforce supported Python versions for the pinned Ansible runtime.
require_supported_python() (
    series=$(python_series "$1") ||
        die "Unable to determine Python version: $1"

    case "$series" in
        3.12|3.13|3.14)
            ;;
        *)
            die "Python $series is unsupported. Required: 3.12-3.14. Select a compatible interpreter with make bootstrap PYTHON=/path/to/python."
            ;;
    esac
)

# Check that the selected Python supports virtual environments and pip.
python_ready() {
    "$PYTHON" -c 'import venv, ensurepip' >/dev/null 2>&1
}

main() {
    # Check for required project files before changing the system.
    [ -f requirements.txt ] &&
    [ -f ansible/requirements.yml ] ||
        die "Run bootstrap from repository root."

    # Validate the selected interpreter before installing dependencies.
    if command -v "$PYTHON" >/dev/null 2>&1; then
        require_supported_python "$PYTHON"
    elif [ "$PYTHON" != python3 ]; then
        die "Selected Python executable not found: $PYTHON"
    fi

    # Install system prerequisites only when the selected Python is not ready.
    # Automatic APT installation is supported only for the default python3.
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

    # Validate the interpreter after any prerequisite installation.
    require_supported_python "$PYTHON"

    # Create a project-local environment if one does not exist.
    # Preserve existing environments when their Python major and minor
    # version matches the selected interpreter.
    if [ ! -e .venv ] && [ ! -L .venv ]; then
        run "Create Python virtual environment" \
            "$PYTHON" -m venv .venv
    else
        [ -x .venv/bin/python ] ||
            die "Invalid virtual environment. Run make clean-bootstrap."

        selected_series=$(python_series "$PYTHON") ||
            die "Unable to determine selected Python version."

        venv_series=$(python_series .venv/bin/python) ||
            die "Invalid virtual environment. Run make clean-bootstrap."

        [ "$selected_series" = "$venv_series" ] ||
            die "Existing virtual environment uses Python $venv_series, but Python $selected_series was selected. Run make clean-bootstrap, then bootstrap again with the selected interpreter."

        log SKIP "Compatible Python $venv_series environment exists"
    fi

    # Refuse to use an existing environment without working pip.
    .venv/bin/python -m pip --version >/dev/null 2>&1 ||
        die "Invalid virtual environment. Run make clean-bootstrap."

    # Install or reconcile the project's Python dependencies.
    run "Install Python dependencies" \
        .venv/bin/python -m pip install \
        --no-input \
        --disable-pip-version-check \
        -r requirements.txt

    # Install or reconcile project-local Ansible collections.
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
