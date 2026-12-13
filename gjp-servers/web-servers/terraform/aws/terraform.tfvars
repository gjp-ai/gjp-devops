# Configuration guide: ../../../../docs/terraform.md

product_name    = "gjp-web"
environment     = "prod"
profile         = "ganjpaien"
region          = "ap-southeast-1"
public_key_path = "~/.ssh/id_rsa.pub"

vpc_cidr_block = "172.30.0.0/16"
public_subnet = {
  name       = "public-a"
  cidr_block = "172.30.1.0/24"
  zone       = "ap-southeast-1a"
}

# SSH (port 22) access. The public IP of the laptop running Terraform is added
# automatically; re-run ./scripts/plan.sh and ./scripts/apply.sh after your IP changes (new network/ISP lease).
ssh_from_current_ip = true

# Extra fixed public IPs allowed to SSH, e.g. ["203.0.113.10/32"].
# SSM works without SSH: terraform output -raw ssm_session_command
team_ips = []

# --- Cost: every setting that changes the monthly bill -----------------------
# Sized for a personal React site served by Nginx, budget < $10/month.
# Estimates: on-demand ap-southeast-1 (Singapore), USD, 730 h/month, before tax.
# Verify with https://calculator.aws before changing. Details: README.md "Cost".
#
# Fixed (not configurable): Elastic IP / public IPv4  ~ $3.65/mo
# Free: VPC, subnet, IGW, security group, IAM, SSM Session Manager, DLM itself.
# Usage-based: data transfer out ~ $0.12/GB after the first 100 GB/month (free tier).

# ARM (Graviton) instance; the AMI pattern must match its architecture (arm64).
instance_type    = "t4g.nano" # 2 vCPU burst, 0.5 GiB RAM, ~ $3.9/mo (t4g.micro 1 GiB ~ $7.7 -> over budget)
ami_name_pattern = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-arm64-server-*"
cpu_credits      = "standard" # standard: $0 extra; unlimited: + ~$0.05 per vCPU-hour above baseline

root_volume_size = 10 # GiB gp3, ~ $0.096/GB-mo -> ~ $0.96/mo (Ubuntu needs >= 8)

enable_backups          = true # daily EBS snapshots, incremental, ~ $0.05/GB-mo of changed data
snapshot_retention_days = 3    # a static site rarely changes; ~ $0.1-0.3/mo
#
# Total at these settings: ~ $8.6-8.9/month + data transfer beyond 100 GB.
