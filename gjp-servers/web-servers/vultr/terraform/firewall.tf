resource "vultr_firewall_group" "web" {
  description = "${local.name_prefix} web: HTTP/HTTPS public, SSH from trusted IPs"
}

# Public web traffic, IPv4 and IPv6.
resource "vultr_firewall_rule" "web" {
  for_each = {
    "http-v4"  = { ip_type = "v4", subnet = "0.0.0.0", port = "80" }
    "https-v4" = { ip_type = "v4", subnet = "0.0.0.0", port = "443" }
    "http-v6"  = { ip_type = "v6", subnet = "::", port = "80" }
    "https-v6" = { ip_type = "v6", subnet = "::", port = "443" }
  }

  firewall_group_id = vultr_firewall_group.web.id
  protocol          = "tcp"
  ip_type           = each.value.ip_type
  subnet            = each.value.subnet
  subnet_size       = 0
  port              = each.value.port
  notes             = each.key
}

resource "vultr_firewall_rule" "ssh" {
  for_each = local.ssh_cidrs

  firewall_group_id = vultr_firewall_group.web.id
  protocol          = "tcp"
  ip_type           = "v4"
  subnet            = split("/", each.value)[0]
  subnet_size       = tonumber(split("/", each.value)[1])
  port              = "22"
  notes             = "ssh ${each.value}"
}

# Public IPv4 of the machine running Terraform, e.g. your laptop.
data "http" "current_ip" {
  count = var.ssh_from_current_ip ? 1 : 0
  url   = "https://checkip.amazonaws.com"

  lifecycle {
    postcondition {
      condition     = self.status_code == 200 && can(cidrnetmask("${chomp(self.response_body)}/32"))
      error_message = "Could not look up the current public IPv4; set ssh_from_current_ip = false or add it to team_ips."
    }
  }
}
