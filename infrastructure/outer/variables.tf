# Host directory used by the lab's libvirt storage pool.
variable "lab_storage_path" {
  description = "Host directory for lab storage volumes"
  type        = string
  default     = "/var/lib/libvirt/images/prometheus-lab"
}

# Management subnet for the lab network. Choose a /24 that does not overlap
# with networks already reachable from the host.
variable "management_cidr" {
  description = "Non-overlapping IPv4 /24 management subnet"
  type        = string

  # Ensure the value is valid CIDR notation and uses a /24 prefix.
  validation {
    condition = (
      can(cidrnetmask(var.management_cidr)) &&
      endswith(var.management_cidr, "/24")
    )
    error_message = "Management subnet must be an IPv4 /24."
  }
}

# CPU resources assigned to the first-level hypervisor (L1).
variable "hypervisor_vcpus" {
  description = "Number of virtual CPUs assigned to L1"
  type        = number
  default     = 4

  # Require a positive whole number of virtual CPUs.
  validation {
    condition = (
      var.hypervisor_vcpus >= 1 &&
      floor(var.hypervisor_vcpus) == var.hypervisor_vcpus
    )
    error_message = "vCPU count must be a positive integer."
  }
}

# Memory assigned to the first-level hypervisor (L1), in mebibytes.
variable "hypervisor_memory_mib" {
  description = "Memory assigned to L1 in MiB"
  type        = number
  default     = 6144

  # Require a whole number and enforce the minimum memory allocation.
  validation {
    condition = (
      var.hypervisor_memory_mib >= 2048 &&
      floor(var.hypervisor_memory_mib) == var.hypervisor_memory_mib
    )
    error_message = "Memory must be an integer of at least 2048 MiB."
  }
}