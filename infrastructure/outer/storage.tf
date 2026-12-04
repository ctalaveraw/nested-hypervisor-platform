resource "libvirt_pool" "lab" {
  name = "prometheus-lab"
  type = "dir"

  target = {
    path = var.lab_storage_path
  }
}