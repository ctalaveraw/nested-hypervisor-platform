variable "lab_storage_path" {
  description = "Host directory for lab storage volumes"
  type        = string
  default     = "/var/lib/libvirt/images/prometheus-lab"
}

variable "management_cidr" {
  description = "Non-overlapping IPv4 /24 management subnet"
  type        = string

  validation {
    condition = (
      can(cidrnetmask(var.management_cidr)) &&
      endswith(var.management_cidr, "/24")
    )
    error_message = "Management subnet must be an IPv4 /24."
  }
}