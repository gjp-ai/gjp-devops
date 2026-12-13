# --- General -----------------------------------------------------------------

variable "product_name" {
  description = "Product name, used as a prefix for labels and the hostname."
  type        = string

  validation {
    condition     = length(var.product_name) <= 24 && can(regex("^[a-z]([a-z0-9]|-[a-z0-9]){2,}$", var.product_name))
    error_message = "product_name must be 3-24 chars: lowercase letters, digits and single hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "test", "staging", "prod"], var.environment)
    error_message = "environment must be one of dev, test, staging, prod."
  }
}

variable "region" {
  description = "Vultr region ID, e.g. sgp (Singapore). List: curl -s https://api.vultr.com/v2/regions"
  type        = string
}

variable "os_name" {
  description = "Vultr OS name, exactly as listed by https://api.vultr.com/v2/os (latest LTS: Ubuntu 26.04, supported to 2031)"
  type        = string
  default     = "Ubuntu 26.04 LTS x64"
}

# --- Access ------------------------------------------------------------------

variable "public_key_path" {
  description = "Path to the SSH public key installed for root (used by you and Ansible)."
  type        = string
}

variable "ssh_from_current_ip" {
  description = "Allow SSH from the public IPv4 of the machine running Terraform (looked up at plan time)."
  type        = bool
  default     = true
}

variable "team_ips" {
  description = "Extra fixed public IPv4 CIDRs allowed to SSH (port 22)."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for c in var.team_ips :
      can(cidrnetmask(c)) && try(cidrsubnet(c, 0, 0) == c, false) && !endswith(c, "/0")
    ])
    error_message = "team_ips must be IPv4 network CIDRs (e.g. 203.0.113.10/32) and must not be /0."
  }
}

# --- Cost (everything that changes the monthly bill) --------------------------
# Values are set together in the "Cost" block of terraform.tfvars.

variable "plan" {
  description = "Vultr plan ID. vc2-1c-1gb = 1 vCPU, 1 GB RAM, 25 GB SSD, 1 TB transfer. List: curl -s https://api.vultr.com/v2/plans"
  type        = string
  default     = "vc2-1c-1gb"
}

variable "backups" {
  description = "Vultr automatic backups (adds 20% to the plan price)."
  type        = bool
  default     = false
}

variable "enable_ipv6" {
  description = "Give the server an IPv6 address as well (free)."
  type        = bool
  default     = true
}
