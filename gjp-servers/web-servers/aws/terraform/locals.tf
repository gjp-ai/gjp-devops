locals {
  name_prefix = "${var.product_name}-${var.environment}"

  # Subnet must be a canonical network CIDR inside the VPC range.
  vpc_prefix_len    = tonumber(split("/", var.vpc_cidr_block)[1])
  subnet_prefix_len = tonumber(split("/", var.public_subnet.cidr_block)[1])
  subnet_in_vpc = (
    cidrsubnet(var.public_subnet.cidr_block, 0, 0) == var.public_subnet.cidr_block &&
    local.subnet_prefix_len >= local.vpc_prefix_len &&
    cidrsubnet("${cidrhost(var.public_subnet.cidr_block, 0)}/${local.vpc_prefix_len}", 0, 0) == var.vpc_cidr_block
  )

  # Termination protection: explicit setting wins, otherwise on for prod.
  termination_protection = coalesce(var.termination_protection, var.environment == "prod")

  # SSH sources: fixed team IPs plus, optionally, this machine's public IP.
  current_ip_cidr = var.ssh_from_current_ip ? ["${chomp(data.http.current_ip[0].response_body)}/32"] : []
  ssh_cidrs       = toset(concat(var.team_ips, local.current_ip_cidr))
}
