resource "libvirt_pool" "lab" {
  name = "prometheus-lab"
  type = "dir"

  target = {
    path = var.lab_storage_path
  }
}

resource "libvirt_volume" "ubuntu_base" {
  name = "ubuntu-noble-${local.image.release}.qcow2"
  pool = libvirt_pool.lab.name

  target = {
    format = {
      type = "qcow2"
    }
  }

  create = {
    content = {
      url = local.image_path
    }
  }

  lifecycle {
    precondition {
      condition = try(
        filesha256(local.image_path) == local.image.sha256,
        false
      )
      error_message = "Cloud image missing or invalid. Run make image."
    }
  }
}

resource "libvirt_volume" "hypervisor_root" {
  name       = "prometheus-hypervisor.qcow2"
  pool       = libvirt_pool.lab.name
  capacity   = 40 * 1024 * 1024 * 1024
  allocation = 0

  target = {
    format = {
      type = "qcow2"
    }
  }

  backing_store = {
    path = libvirt_volume.ubuntu_base.path

    format = {
      type = "qcow2"
    }
  }
}