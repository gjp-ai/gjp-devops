locals {
  name_prefix = "${var.product_name}-${var.environment}"

  # SSH sources: fixed team IPs plus, optionally, this machine's public IP.
  current_ip_cidr = var.ssh_from_current_ip ? ["${chomp(data.http.current_ip[0].response_body)}/32"] : []
  ssh_cidrs       = toset(concat(var.team_ips, local.current_ip_cidr))

  ssh_public_key = trimspace(file(pathexpand(var.public_key_path)))
}
