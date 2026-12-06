resource "libvirt_network" "management" {
  name      = "prometheus-mgmt"
  autostart = false

  forward = {
    mode = "nat"
  }

  ips = [
    {
      family  = "ipv4"
      address = cidrhost(var.management_cidr, 1)
      prefix  = 24

      dhcp = {
        ranges = [
          {
            start = cidrhost(var.management_cidr, 100)
            end   = cidrhost(var.management_cidr, 199)
          }
        ]
      }
    }
  ]
}