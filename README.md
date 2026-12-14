# Prometheus Infrastructure Lab

A reproducible, disposable infrastructure lab built with open-source DevOps tooling and nested virtualization.

## Objectives

- Idempotent infrastructure provisioning and configuration.
- Consistent local and CI workflows through Make.
- Isolated virtual infrastructure using QEMU/KVM and libvirt.
- Automated application deployment and infrastructure observability.
- Network-independent serial console recovery.

## Architecture

Planned infrastructure topology:

```text
Physical Linux Host (L0)
└── Lab Hypervisor (L1)
    ├── Application VM (L2)
    │   └── Docker Compose / Nginx
    └── Monitoring VM (L2)
        └── Prometheus
```

## Technology Stack

| Tool | Purpose |
| --- | --- |
| Make | Workflow orchestration |
| Shell / Python | Bootstrap and environment inspection |
| Ansible | System configuration |
| OpenTofu | Infrastructure provisioning |
| QEMU/KVM / libvirt | Virtualization |
| Cloud-init | Instance initialization |
| Docker Compose | Application deployment |
| Prometheus | Observability |

### Storage attachment strategy

The lab uses libvirt-managed QCOW2 volumes with a shared Ubuntu base image and a writable overlay for each virtual machine.

Domains reference the resolved file paths of managed volumes rather than pool/volume identifiers. This addresses observed QEMU storage access failures on the tested AppArmor-enabled libvirt environment.

This approach preserves:

- Declarative storage lifecycle management.
- Implicit OpenTofu resource dependencies.
- Configurable storage pool locations.
- QCOW2 copy-on-write functionality.
- AppArmor and DAC security enforcement.

The trade-off is that domain disk attachments depend on file-based storage. Alternative storage backends may require a different attachment configuration.

Reevaluate pool/volume references when upgrading libvirt or its OpenTofu provider.

Related upstream issue: <https://github.com/dmacvicar/terraform-provider-libvirt/issues/1354>

## Prerequisites

- Debian-family Linux host (x86_64), tested on Ubuntu 24.04 LTS.
- Python 3.12–3.14.
- GNU Make.
- Hardware-assisted nested virtualization with accessible KVM.
- Sufficient memory and storage.
- Authorized administrative privileges.

The default storage preflight requires 40 GiB for lab storage and 5 GiB of host headroom. These requirements are configurable.

## Getting Started

```bash
make             # Display available targets
make bootstrap   # Initialize the automation runtime
make validate    # Validate shell and Ansible syntax
make preflight   # Verify host prerequisites
make check -e ANSIBLE_ARGS=-K  # Preview supported configuration changes
make host ANSIBLE_ARGS=-K     # Provision host dependencies
```

OpenTofu repository configuration and installation are skipped during Ansible check mode.

### Bootstrap Diagnostics

Bootstrap reports concise operational status by default. Enable verbose output to inspect the underlying commands and diagnostics:

```bash
make bootstrap VERBOSE=1
```

Shared shell functions can be tested independently without installing dependencies or provisioning infrastructure:

```bash
make test-shell
```

## Repository Layout

```text
.
├── ansible/
│   ├── host.yml
│   ├── requirements.yml
│   └── tasks/
├── scripts/
│   ├── bootstrap.sh
│   └── lib/
│       └── common.sh
│   └── probes/
│       └── storage.py
├── tests/
│       └── test-common.sh
├── ansible.cfg
├── requirements.txt
├── Makefile
└── README.md
```

## Troubleshooting

### Privilege Escalation Timeout

Some devices use biometric authentication or additional authentication mechanisms that may exceed Ansible's default privilege escalation timeout.

Increase the timeout through runtime arguments if necessary:

```bash
make host ANSIBLE_ARGS="-K -e ansible_local_become_success_timeout=60"
```

The same override can be used during check mode:

```bash
make check ANSIBLE_ARGS="-K -e ansible_local_become_success_timeout=60"
```

Omit `ANSIBLE_ARGS=-K` in environments with authorized noninteractive privilege escalation.

### Python Compatibility

The pinned Ansible controller runtime requires Python 3.12–3.14.

Bootstrap uses `python3` by default:

```bash
make bootstrap
```

On systems with an older default Python version, select a separately
installed compatible interpreter:

```bash
make bootstrap PYTHON=/usr/bin/python3.12
```

The selected interpreter must support `venv` and `ensurepip`.

Bootstrap rejects unsupported Python versions and existing virtual
environments that use a different Python major or minor version.

To intentionally rebuild the local automation environment:

```bash
make clean-bootstrap
make bootstrap PYTHON=/usr/bin/python3.12
```

Bootstrap does not automatically add third-party Python repositories
or replace the system Python interpreter.

