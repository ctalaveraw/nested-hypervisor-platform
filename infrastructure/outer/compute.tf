# Define the L1 hypervisor virtual machine.
resource "libvirt_domain" "hypervisor" {
  name        = local.vm_name
  type        = "kvm"
  memory      = var.hypervisor_memory_mib
  memory_unit = "MiB"
  vcpu        = var.hypervisor_vcpus

  # Do not start the the VM and do not start it automatically with the host.
  running   = false
  autostart = false

  # Expose host CPU features to the guest for nested virtualization workloads.
  cpu = {
    mode = "host-passthrough"
  }

  # Use a 64-bit x86 machine with the Q35 chipset.
  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
  }

  devices = {
    disks = [
      {
        # Attach the hypervisor's writable qcow2 root disk.
        device = "disk"

        driver = {
          name = "qemu"
          type = "qcow2"
        }

        # Use the managed volume's resolved file path rather than a
        # pool/volume source reference.
        #
        # On the tested Ubuntu/libvirt/AppArmor environment, volume
        # references caused QEMU access failures for QCOW2 backing
        # images despite valid filesystem permissions.
        #
        # File sources allow the VM to start with AppArmor enforcing.
        # Keep the resource reference to preserve dependency ordering
        # and configurable storage paths.
        #
        # Related upstream issue:
        # https://github.com/dmacvicar/terraform-provider-libvirt/issues/1354
        source = {
          file = {
            file = libvirt_volume.hypervisor_root.path
          }
        }

        # Present the root disk as a VirtIO block device.
        target = {
          dev = "vda"
          bus = "virtio"
        }
      },
      {
        # Attach the cloud-init seed as a read-only CD-ROM.
        device    = "cdrom"
        read_only = true

        driver = {
          name = "qemu"
          type = "raw"
        }

        # Use a managed file source consistently with the root disk.
        # Pool/volume attachment also produced an ISO access denial
        # despite the QEMU service account having read access.
        source = {
          file = {
            file = libvirt_volume.seed.path
          }
        }

        target = {
          dev = "sda"
          bus = "sata"
        }
      }
    ]

    # Connect the VM to the lab management network using a VirtIO NIC.
    interfaces = [
      {
        model = {
          type = "virtio"
        }

        source = {
          network = {
            network = libvirt_network.management.name
          }
        }
      }
    ]

    # Provide a pseudo-terminal-backed serial port for guest console access.
    serials = [
      {
        source = {
          pty = {
            path = ""
          }
        }

        target = {
          port = 0
        }
      }
    ]

    # Expose the serial port as the VM's console.
    consoles = [
      {
        source = {
          pty = {
            path = ""
          }
        }

        target = {
          type = "serial"
          port = 0
        }
      }
    ]
  }
}
