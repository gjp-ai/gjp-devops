output "server_ipv4" {
  description = "Public IPv4 of the server (point your domain's A record here)."
  value       = vultr_instance.web.main_ip
}

output "server_ipv6" {
  description = "Public IPv6 of the server (AAAA record), if enabled."
  value       = vultr_instance.web.v6_main_ip
}

output "ssh_command" {
  description = "SSH command (root, key-based)."
  value       = "ssh root@${vultr_instance.web.main_ip}"
}

output "ansible_inventory" {
  description = "Inventory line for Ansible, e.g. append to your hosts file."
  value       = "${vultr_instance.web.label} ansible_host=${vultr_instance.web.main_ip} ansible_user=root"
}

output "ssh_allowed_cidrs" {
  description = "CIDRs currently allowed to SSH."
  value       = sort(tolist(local.ssh_cidrs))
}

output "plan_monthly_cost_usd" {
  description = "Vultr list price of the plan per month (before backups and tax)."
  value       = data.vultr_plan.web.monthly_cost
}

output "estimated_monthly_cost_usd" {
  description = "Plan price plus backups (20%) if enabled."
  value       = var.backups ? data.vultr_plan.web.monthly_cost * 1.2 : data.vultr_plan.web.monthly_cost
}
