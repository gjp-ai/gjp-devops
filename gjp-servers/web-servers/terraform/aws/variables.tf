# --- General -----------------------------------------------------------------

variable "product_name" {
  description = "Product name, used as a prefix for resource names."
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

variable "profile" {
  description = "AWS CLI profile name (aws configure list-profiles)."
  type        = string
}

variable "region" {
  description = "AWS region to deploy into, e.g. ap-southeast-1."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}(-[a-z]+)+-[0-9]$", var.region))
    error_message = "region must be an AWS region code such as ap-southeast-1."
  }
}

# --- Network -----------------------------------------------------------------

variable "vpc_cidr_block" {
  description = "IPv4 CIDR block for the VPC."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr_block)) && try(cidrsubnet(var.vpc_cidr_block, 0, 0) == var.vpc_cidr_block, false)
    error_message = "vpc_cidr_block must be a valid IPv4 network CIDR, e.g. 172.30.0.0/16."
  }
}

variable "public_subnet" {
  description = "Public subnet for the web server."
  type = object({
    name       = string
    cidr_block = string
    zone       = string
  })
}

# --- Access ------------------------------------------------------------------

variable "public_key_path" {
  description = "Path to the SSH public key registered as the EC2 key pair."
  type        = string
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

variable "ssh_from_current_ip" {
  description = "Also allow SSH from the public IPv4 of the machine running Terraform (looked up at plan time)."
  type        = bool
  default     = true
}

# --- Compute -----------------------------------------------------------------

variable "ami_name_pattern" {
  description = "Canonical AMI name pattern. Use ...-arm64-... for Graviton (t4g) instance types."
  type        = string
  default     = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-arm64-server-*"
}

variable "termination_protection" {
  description = "EC2 termination protection. null = on for prod, off otherwise. Set false before destroy or -replace."
  type        = bool
  default     = null
}

# --- Cost (everything that changes the monthly bill) --------------------------
# Values are set together in the "Cost" block of terraform.tfvars.

variable "instance_type" {
  description = "EC2 instance type. Its CPU architecture must match ami_name_pattern (t4g = arm64, t3 = amd64)."
  type        = string
  default     = "t4g.nano"
}

variable "cpu_credits" {
  description = "Burstable (t-family) CPU credit mode: standard = throttle at baseline, no surcharge; unlimited = burst and pay per extra vCPU-hour."
  type        = string
  default     = "standard"

  validation {
    condition     = contains(["standard", "unlimited"], var.cpu_credits)
    error_message = "cpu_credits must be standard or unlimited."
  }
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB."
  type        = number
  default     = 10

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 16384
    error_message = "root_volume_size must be between 8 and 16384 GiB."
  }
}

variable "enable_backups" {
  description = "Create the daily EBS snapshot policy (snapshots are billed per GB-month)."
  type        = bool
  default     = true
}

variable "snapshot_retention_days" {
  description = "Number of daily root-volume snapshots to keep."
  type        = number
  default     = 3

  validation {
    condition     = var.snapshot_retention_days >= 1 && var.snapshot_retention_days <= 1000
    error_message = "snapshot_retention_days must be between 1 and 1000."
  }
}
