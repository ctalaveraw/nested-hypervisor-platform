# Prometheus Infrastructure Lab

A reproducible, disposable infrastructure lab built with open-source DevOps tooling and nested virtualization.

## Objectives

- Idempotent infrastructure provisioning and configuration.
- Consistent local and CI workflows through Make.
- Isolated virtual infrastructure using QEMU/KVM and libvirt.
- Automated application deployment and infrastructure observability.
- Network-independent serial console recovery.

## Architecture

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
|---|---|
| Make | Workflow orchestration |
| Shell / Python | Bootstrap and environment inspection |
| Ansible | System configuration |
| OpenTofu | Infrastructure provisioning |
| QEMU/KVM / libvirt | Virtualization |
| Cloud-init | Instance initialization |
| Docker Compose | Application deployment |
| Prometheus | Observability |

## Prerequisites

- Debian-family Linux host (x86_64)
- Python 3.12 or compatible version
- GNU Make
- Hardware-assisted nested virtualization
- Sufficient memory and storage
- Appropriate administrative privileges

## Getting Started

```bash
make             # Display available targets
make bootstrap   # Initialize the automation runtime
make validate    # Validate configuration syntax
make preflight   # Verify host prerequisites
make check       # Preview Ansible configuration changes
```

