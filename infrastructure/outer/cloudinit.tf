# Build the cloud-init data disk used to configure the guest on first boot.
resource "libvirt_cloudinit_disk" "init" {
  name = "${local.vm_name}-init"

  # Render the cloud-init template with guest identity and runtime credentials.
  # Mark user_data sensitive so Terraform/OpenTofu redacts it in normal output.
  user_data = sensitive(templatefile(
    "${path.module}/templates/cloud-init.yaml.tftpl",
    {
      hostname       = local.vm_name
      username       = local.guest_user
      ssh_public_key = trimspace(file("${local.runtime_path}/credentials/id_ed25519.pub"))
      recovery_hash  = trimspace(file("${local.runtime_path}/credentials/recovery.hash"))
    }
  ))

  # Provide instance identity and hostname metadata to cloud-init.
  meta_data = yamlencode({
    instance-id    = local.vm_name
    local-hostname = local.vm_name
  })
}

# Store the generated cloud-init data disk in the lab storage pool.
resource "libvirt_volume" "seed" {
  name = "${local.vm_name}-seed.iso"
  pool = libvirt_pool.lab.name

  # Use raw format and restrict the volume's filesystem permissions.
  target = {
    format = {
      type = "raw"
    }

    permissions = {
      mode = "0600"
    }
  }

  # Populate the volume from the cloud-init disk generated above.
  create = {
    content = {
      url = libvirt_cloudinit_disk.init.path
    }
  }
}
