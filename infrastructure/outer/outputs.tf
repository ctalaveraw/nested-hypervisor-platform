# Expose the outer hypervisor's libvirt domain name.
output "hypervisor_name" {
  description = "Name of the outer hypervisor domain"
  value       = libvirt_domain.hypervisor.name
}

# Expose the domain UUID, which remains stable across ordinary VM restarts.
output "hypervisor_uuid" {
  description = "Persistent libvirt domain identifier"
  value       = libvirt_domain.hypervisor.uuid
}

# Expose the name of the management network used by the hypervisor.
output "management_network" {
  description = "Libvirt management network name"
  value       = libvirt_network.management.name
}

# Expose the guest account name used for automation.
output "guest_user" {
  description = "Guest automation account"
  value       = local.guest_user
}
