# AWS web server (Terraform)

Provisions one Ubuntu 24.04 web server (ARM `t4g.nano`, < $10/month) for a React site in `ap-southeast-1`: a VPC with a public
subnet, a security group (HTTP/HTTPS public, SSH only from trusted IPs), an EC2
instance with an Elastic IP, SSM Session Manager access, and daily EBS snapshots.
State is stored in S3.

Full reference (every input, resource and design decision):
[docs/terraform.md](../../../../docs/terraform.md).

## Prerequisites

- Terraform `>= 1.10` (`brew install terraform`)
- AWS CLI v2, with the profile from `terraform.tfvars` configured:
  ```bash
  aws configure --profile ganjpaien          # or: aws configure sso --profile ganjpaien
  aws sts get-caller-identity --profile ganjpaien
  ```
- An SSH public key at the path in `public_key_path` (default `~/.ssh/id_rsa.pub`)
- Optional, for `./scripts/ssm.sh`: the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)
  (`brew install --cask session-manager-plugin`)

## First-time setup

Run from anywhere (the scripts switch to this folder themselves):

```bash
./scripts/bootstrap.sh   # one-off: creates the S3 state bucket and writes backend.hcl
./scripts/init.sh        # connects Terraform to the S3 backend
./scripts/plan.sh        # shows what will be created; read it
./scripts/apply.sh       # applies exactly the plan you reviewed
./scripts/output.sh      # shows the server's IP, instance ID, SSH/SSM commands
```

Then commit `backend.hcl`, `bootstrap/backend.tf` and `.terraform.lock.hcl`.
Never commit `*.tfstate` or `tfplan` (already in `.gitignore`).

## Day-to-day

| Task | Command |
| --- | --- |
| See all scripts | `ls scripts/` (each starts with a one-line comment) |
| Change something | edit `terraform.tfvars` or a `.tf` file, then `./scripts/plan.sh` and `./scripts/apply.sh` |
| Format code | `terraform fmt` |
| Upgrade providers | `./scripts/init.sh -upgrade` |
| Connect with SSH | `./scripts/ssh.sh` |
| Connect without SSH | `./scripts/ssm.sh` |
| Discard a saved plan | `rm tfplan` |

## SSH access

Your laptop's current public IP is added to the security group automatically on
every `./scripts/plan.sh` (`ssh_from_current_ip = true`). If your IP changes (new network,
new ISP lease), SSH stops working until you run `./scripts/plan.sh` and `./scripts/apply.sh` again.
For fixed IPs, add them to `team_ips`, e.g. `["203.0.113.10/32"]`.
`./scripts/ssm.sh` always works, without SSH.

## Cost

All settings that change the monthly bill are grouped in the **Cost** block at the
end of `terraform.tfvars` (declared in the "Cost" section of `variables.tf`).
Estimates are on-demand Singapore (`ap-southeast-1`) prices in USD for 730 hours a
month, before tax. Prices change: confirm in the [AWS Pricing Calculator](https://calculator.aws).

| Item | Setting | Current value | Est. USD/month |
| --- | --- | --- | --- |
| EC2 instance | `instance_type` (+ matching `ami_name_pattern`) | `t4g.nano` (ARM, 0.5 GiB) | ~3.9 (t4g.micro ~7.7, t3.small ~19.3) |
| CPU burst | `cpu_credits` | `standard` | 0 (`unlimited`: ~0.05 per vCPU-hour above baseline) |
| Root disk (gp3) | `root_volume_size` | 10 GiB | ~0.96 (~0.096 per GiB) |
| Snapshots | `enable_backups`, `snapshot_retention_days` | on, 3 days | ~0.1–0.3 |
| Public IPv4 (Elastic IP) | fixed | 1 | ~3.65 |
| Data transfer out | usage | n/a | free up to 100 GiB, then ~0.12 per GiB |
| S3 state bucket | fixed | tiny | < 0.05 |
| VPC, IGW, security group, IAM, SSM, DLM | n/a | n/a | free |
| **Total** | | | **~8.6–8.9** |

This is sized for a React site served as static files by Nginx; it is not enough
for Spring Boot or MySQL. A 1 GiB swap file is created on first boot. Don't build
the React app on the server (build on your laptop, upload `build/`).

Ways to save more: turn off `enable_backups` (the site can be rebuilt from git), or
buy a 1-year Compute Savings Plan in the AWS console. The public IPv4 charge applies
to any internet-facing EC2 instance and cannot be configured away.

## Destroying

Production has EC2 termination protection. To remove everything:

1. Set `termination_protection = false` in `terraform.tfvars`.
2. `./scripts/plan.sh` and `./scripts/apply.sh`.
3. `./scripts/destroy.sh`.

The S3 state bucket is not removed (it has `prevent_destroy`).

## Files

| File | Contents |
| --- | --- |
| `scripts/` | Workflow scripts: `bootstrap.sh`, `init.sh`, `plan.sh`, `apply.sh`, `output.sh`, `ssh.sh`, `ssm.sh`, `destroy.sh` (`_common.sh` is shared setup) |
| `terraform.tfvars` | Values for this deployment |
| `variables.tf` | Inputs, defaults and validation |
| `versions.tf` / `providers.tf` | Terraform/provider versions, S3 backend, AWS provider and default tags |
| `locals.tf` | Naming and derived values |
| `network.tf` | VPC, subnet, internet gateway, routing |
| `security.tf` | Security group and rules, current-IP lookup |
| `compute.tf` | AMI lookup, key pair, EC2 instance, Elastic IP |
| `iam.tf` | Instance role for SSM |
| `backup.tf` | Daily EBS snapshot policy |
| `outputs.tf` | Outputs |
| `bootstrap/` | One-off config that creates the S3 state bucket (separate state; run via `./scripts/bootstrap.sh`) |
