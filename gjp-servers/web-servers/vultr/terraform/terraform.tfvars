# Configuration guide: README.md

product_name    = "gjp-web"
environment     = "prod"
region          = "sgp" # Singapore
public_key_path = "~/.ssh/id_rsa.pub"

# SSH (port 22) access. The public IP of the laptop running Terraform is added
# automatically; re-run ./scripts/plan.sh and ./scripts/apply.sh after your IP changes.
ssh_from_current_ip = true

# Extra fixed public IPs allowed to SSH, e.g. ["203.0.113.10/32"].
team_ips = []

# --- Cost: every setting that changes the monthly bill -----------------------
# Vultr list prices in USD, before tax. Public IPv4, 25 GB SSD and 1 TB/month of
# transfer are included in the plan price. `./scripts/output.sh` shows the live plan price.
# Check https://www.vultr.com/pricing/ before changing.

plan        = "vc2-1c-1gb" # 1 vCPU, 1 GB RAM, 25 GB SSD, 1 TB transfer: ~ $5/mo
backups     = false        # true = Vultr daily backups, +20% (~ $1/mo)
enable_ipv6 = true         # free
#
# Total: ~ $5/month (~ $6 with backups). Billed hourly while the server exists,
# even when it is powered off; ./scripts/destroy.sh stops the billing.
