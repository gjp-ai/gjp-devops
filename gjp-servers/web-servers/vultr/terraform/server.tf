data "vultr_os" "ubuntu" {
  filter {
    name   = "name"
    values = [var.os_name]
  }
}

data "vultr_plan" "web" {
  filter {
    name   = "id"
    values = [var.plan]
  }
}

resource "vultr_ssh_key" "admin" {
  name    = local.name_prefix
  ssh_key = local.ssh_public_key
}

resource "vultr_instance" "web" {
  label             = "${local.name_prefix}-web"
  hostname          = "${local.name_prefix}-web"
  region            = var.region
  plan              = var.plan
  os_id             = data.vultr_os.ubuntu.id
  ssh_key_ids       = [vultr_ssh_key.admin.id]
  firewall_group_id = vultr_firewall_group.web.id
  enable_ipv6       = var.enable_ipv6
  backups           = var.backups ? "enabled" : "disabled"
  ddos_protection   = false
  activation_email  = false
  tags              = [var.product_name, var.environment, "terraform"]

  dynamic "backups_schedule" {
    for_each = var.backups ? [1] : []

    content {
      type = "daily"
      hour = 18 # UTC = 02:00 SGT
    }
  }

  # No user_data: Terraform only creates the server. All software and OS
  # configuration is done afterwards with Ansible.

  lifecycle {
    precondition {
      condition     = contains(data.vultr_plan.web.locations, var.region)
      error_message = "Plan ${var.plan} is not available in region ${var.region}."
    }
  }
}
