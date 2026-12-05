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
    # Start the VM when applied, but do not start it automatically with the host.
    running   = true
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

          source = {
            volume = {
              pool   = libvirt_volume.hypervisor_root.pool
              volume = libvirt_volume.hypervisor_root.name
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

          # Use a volume-defined disk store
          source = {
            volume = {
              pool   = libvirt_volume.seed.pool
              volume = libvirt_volume.seed.name
            }
          }

          target = {
            dev = "sda"
            bus = "sata"
          }
        }
      ]
    }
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
