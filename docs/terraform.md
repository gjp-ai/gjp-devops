# Terraform guide

Shared Terraform documentation for `gjp-devops`. Run each configuration from its
own directory; each root configuration has its own inputs, provider settings and
state. The general workflow below applies across this repository. Resource-specific
fields and caveats are documented under the configuration that defines them.

## General workflow

From the Terraform directory you intend to manage:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```

Review the plan before applying. Terraform loads all `.tf` files in the selected
directory together and automatically loads its `terraform.tfvars` file. Check
`variables.tf` for required inputs and `providers.tf`/`versions.tf` for authentication, provider
versions and region settings. Keep credentials outside the repository, protect
state and saved plans, and commit `.terraform.lock.hcl` for reproducibility.

## Configurations

| Configuration | Location | Purpose |
| --- | --- | --- |
| AWS web server | [Terraform directory](../gjp-servers/web-servers/aws/terraform/) | Ubuntu EC2 instance and public networking. |

Add configuration-specific sections here as additional Terraform scripts are
introduced. The AWS fields below apply to the AWS web server configuration;
other configurations may define different inputs and resources.

## AWS web server

The AWS web server configuration provisions a VPC, one public subnet, an internet
gateway and route table, a locked-down default security group, a web security
group, an SSH key pair, one Ubuntu 24.04 EC2 instance with a static Elastic IP,
an SSM instance role, and a daily EBS snapshot policy. It does not install a web
server or configure TLS; configure the instance separately after provisioning
(for example with the Ansible playbooks in this repository).

Edit [`terraform.tfvars`](../gjp-servers/web-servers/aws/terraform/terraform.tfvars) to supply deployment values.
Terraform loads that file automatically when run from the Terraform directory.

### Requirements

- Terraform `>= 1.10` and AWS provider `~> 6.0` (see `versions.tf`).
- An AWS CLI profile with permission to manage EC2, VPC, IAM roles/instance profiles and DLM.
- The AWS CLI Session Manager plugin, if you connect with SSM instead of SSH.

### Input reference

Inputs without a default must be set in `terraform.tfvars`.

| Input | Default | Meaning and constraints |
| --- | --- | --- |
| `product_name` | required | Prefix for resource names, currently `gjp-web`. Validated: 3–24 chars, lowercase letters, digits and single hyphens, starting with a letter and not ending with a hyphen. Changing it renames, and may replace, resources. |
| `environment` | required | Deployment stage, currently `prod`. Validated: one of `dev`, `test`, `staging`, `prod`. `prod` enables EC2 termination protection unless `termination_protection` overrides it. |
| `profile` | required | Local AWS CLI profile, currently `ganjpaien`. List with `aws configure list-profiles`. |
| `region` | required | AWS region, currently `ap-southeast-1` (Singapore). Validated as a region code and passed to the provider, so it is the region actually used. |
| `vpc_cidr_block` | required | VPC IPv4 range, currently `172.30.0.0/16`. Validated as an IPv4 network CIDR (no host bits). Choose a range that does not overlap networks you plan to connect. |
| `public_subnet` | required | Object with `name`, `cidr_block` and `zone`; see below. All three keys are type-checked. |
| `public_key_path` | required | OpenSSH public key registered as the EC2 key pair, currently `~/.ssh/id_rsa.pub`. `~` is expanded. Prefer an ed25519 key (`ssh-keygen -t ed25519`). |
| `team_ips` | `[]` | Extra fixed public CIDRs allowed to SSH on port 22, e.g. `["203.0.113.10/32"]`. Validated: IPv4 network CIDRs only (`1.2.3.4/24` with host bits is rejected), and any `/0` (open to the internet) is rejected. |
| `ssh_from_current_ip` | `true` | Also allow SSH from the public IPv4 of the machine running Terraform (your laptop). Turn off when running from CI. |
| `instance_type` | `t4g.nano` | Instance type. A plan-time precondition checks that it supports the AMI's architecture. |
| `ami_name_pattern` | Ubuntu 24.04 arm64 gp3 | Canonical AMI name pattern; must match the instance architecture (`arm64` for `t4g`, `amd64` for `t3`). |
| `termination_protection` | `null` | EC2 termination protection. `null` = on for `prod`, off otherwise. Set `false` and apply before `destroy` or `-replace`. |
| `cpu_credits` | `standard` | t-family burst billing: `standard` throttles at baseline at no extra cost; `unlimited` bursts and bills extra vCPU-hours. |
| `enable_backups` | `true` | Creates the DLM daily snapshot policy and its role. |
| `root_volume_size` | `10` | Root EBS volume size in GiB (8–16384). Can be enlarged later, not shrunk. |
| `snapshot_retention_days` | `3` | Number of daily root-volume snapshots kept by DLM (1–1000). |

#### Subnet fields

| Key | Meaning | How to choose |
| --- | --- | --- |
| `name` | Display-name suffix, currently `public-a`. | Free-form; does not select an AZ. |
| `cidr_block` | Subnet range, currently `172.30.1.0/24`. | /16–/28 network CIDR inside the VPC range (checked by a precondition). AWS reserves five addresses per subnet. |
| `zone` | Availability Zone, currently `ap-southeast-1a`. | Must be in `region` (checked by a precondition at plan time). List with `aws ec2 describe-availability-zones --region ap-southeast-1`. |

### Cost settings

Every input that changes the monthly bill (`instance_type`, `cpu_credits`,
`root_volume_size`, `enable_backups`, `snapshot_retention_days`) is grouped in the
**Cost** block of `terraform.tfvars`, with per-line estimates. See the Cost table in
the Terraform folder's [README](../gjp-servers/web-servers/aws/terraform/README.md#cost).

### Configure and verify the AWS profile

For access-key authentication:

```bash
aws configure --profile ganjpaien
```

If using IAM Identity Center, use `aws configure sso --profile ganjpaien` instead.
Keep credentials in local AWS configuration, outside Terraform files and Git.
Check the identity before provisioning:

```bash
aws sts get-caller-identity --profile ganjpaien
```

### Access rules

| Rule | Source | Notes |
| --- | --- | --- |
| TCP 80 (HTTP) | `0.0.0.0/0` | Public web traffic. |
| TCP 443 (HTTPS) | `0.0.0.0/0` | Public web traffic. |
| TCP 22 (SSH) | each CIDR in `team_ips` | One rule per CIDR. |
| TCP 22 (SSH) | your current public IP `/32` | Added when `ssh_from_current_ip = true`; looked up from `https://checkip.amazonaws.com` at plan time. Re-run `./scripts/plan.sh` and `./scripts/apply.sh` after your IP changes. |
| All egress | `0.0.0.0/0` | IPv4 only; the VPC has no IPv6 range. |

The VPC's default security group is managed with no rules, so anything attached to
it by mistake receives no traffic. Rules are separate
`aws_vpc_security_group_ingress_rule` / `egress_rule` resources, so adding or
removing one does not rewrite the whole group.

To get a shell without opening port 22:

```bash
terraform output -raw ssm_session_command | sh
```

### Remote state (S3)

State lives in S3, key `web-servers/aws/terraform.tfstate`, with S3 native locking
(`use_lockfile = true`, no DynamoDB). The bucket is created once by a separate
bootstrap configuration in [`terraform/bootstrap/`](../gjp-servers/web-servers/aws/terraform/bootstrap/):

| Bucket setting | Value |
| --- | --- |
| Name | `gjp-terraform-state-<account-id>` (globally unique) |
| Versioning | Enabled; old state versions expire after 90 days |
| Encryption | SSE-S3 (AES256), plus `encrypt = true` in the backend |
| Access | All public access blocked, ACLs disabled, non-TLS requests denied |
| Protection | `prevent_destroy` |
| Bootstrap state | Stored in the same bucket, key `bootstrap/terraform.tfstate` |

The bootstrap is a separate root configuration with its own state, kept in a
subfolder for discoverability: Terraform ignores subfolders, so the web server
stack never manages (or destroys) the bucket that holds its own state.

First-time setup from your laptop:

```bash
cd gjp-servers/web-servers/aws/terraform
./scripts/bootstrap.sh  # runs bootstrap/apply.sh: creates the bucket, writes
                        # backend.hcl, then moves the bootstrap's own state into the bucket
./scripts/init.sh       # terraform init -backend-config=backend.hcl
./scripts/plan.sh       # review the plan
./scripts/apply.sh      # apply exactly that plan
```

On the first run the bootstrap starts with local state, generates its own
`backend.tf`, and `apply.sh` migrates that state into S3 (the old local file is kept
as `terraform.tfstate.migrated`, gitignored). Later runs use S3 directly, so the
bootstrap can be re-run from any machine. Commit `terraform/bootstrap/backend.tf` and
`terraform/backend.hcl`: both hold only bucket, region and profile (no secrets).
If you ever had local state here, run `./scripts/init.sh -migrate-state` instead to copy
it into S3. Never commit state files; `.gitignore` excludes them.

### File reference

| File | Contents |
| --- | --- |
| `versions.tf` | Terraform and provider version constraints (`aws`, `http`) and the S3 backend (partial; the rest is in `backend.hcl`). |
| `providers.tf` | AWS provider with `profile`, `region` and `default_tags` (`Product`, `Environment`, `ManagedBy`). |
| `backend.hcl` | Generated by `bootstrap/`: bucket, region, profile for the backend. |
| `variables.tf` | Input declarations, grouped by area, with defaults and validation rules. |
| `locals.tf` | `name_prefix` (`<product>-<environment>`), subnet-in-VPC check, termination-protection default and the combined SSH CIDR set. |
| `terraform.tfvars` | Values for this deployment. |
| `network.tf` | VPC, default security group lockdown, internet gateway, public subnet (no auto-assigned public IP; the EIP provides it), route table. |
| `security.tf` | Web security group, its ingress/egress rules, and the current-IP lookup for SSH. |
| `iam.tf` | EC2 role and instance profile with `AmazonSSMManagedInstanceCore` for Session Manager. |
| `compute.tf` | AMI and instance-type lookups, SSH key pair, EC2 instance and Elastic IP. |
| `backup.tf` | DLM role and daily snapshot policy for volumes tagged `Backup = daily`. |
| `outputs.tf` | Outputs listed below. |
| `.gitignore` | Excludes `.terraform/`, state, plans and crash logs. Commit `.terraform.lock.hcl`. |

#### EC2 instance (`compute.tf`)

| Setting | Value and reason |
| --- | --- |
| AMI | Latest Canonical (`099720109477`) image matching `ami_name_pattern` (default Ubuntu 24.04 arm64 `hvm-ssd-gp3`), looked up at plan time. `lifecycle.ignore_changes = [ami]` stops a new AMI release from replacing the server; to upgrade the OS deliberately, set `termination_protection = false`, apply, run `terraform apply -replace=aws_instance.web`, then turn protection back on. |
| Metadata | IMDSv2 only (`http_tokens = "required"`), hop limit 1 so containers cannot read the instance role credentials. Raise to 2 only if a container needs IMDS. |
| Root volume | `gp3`, encrypted, size from `root_volume_size`, tagged `Backup = daily`, deleted on termination (snapshots are the backup). |
| Termination protection | From `termination_protection`; defaults to on for `prod`. Disable it (and apply) before `terraform destroy` or `-replace`. |
| CPU credits | From `cpu_credits`, default `standard` (only on burstable types): the instance is throttled at its baseline instead of billing extra vCPU-hours (t3 default is `unlimited`). If the site is CPU-bound, move up an instance size rather than switching to unlimited. |
| Swap | `user_data` creates a 1 GiB `/swapfile` on first boot, so the 0.5 GiB `t4g.nano` does not run out of memory during `apt` upgrades. |
| Elastic IP | Static public IP, so DNS records and certificates survive stop/start. |

#### Backups (`backup.tf`)

When `enable_backups = true` (default), DLM snapshots every volume tagged `Backup = daily` once a day at 18:00 UTC
(02:00 SGT) and keeps the last `snapshot_retention_days` snapshots. Restore by
creating a volume from a snapshot in **EC2 → Snapshots** and attaching it, or by
launching from an AMI created from the snapshot.

#### Outputs (`outputs.tf`)

| Output | Meaning |
| --- | --- |
| `vpc_id` | VPC ID. |
| `public_subnet_id` | Public subnet ID. |
| `web_security_group_id` | Web security group ID. |
| `web_instance_id` | Instance ID; the SSM target. |
| `web_ami_id` | AMI the instance was launched from. |
| `web_public_ip` | Elastic IP (static); use for DNS A records and the Ansible inventory. |
| `web_public_dns` | Public DNS name of the Elastic IP. |
| `web_private_ip` | Private IP inside the VPC. |
| `ssh_allowed_cidrs` | CIDRs currently allowed to SSH. |
| `ssh_command` | `ssh ubuntu@<eip>`. |
| `ssm_session_command` | Ready-to-run `aws ssm start-session` command. |

### Scripts

The workflow is plain shell scripts in `scripts/`. Each one switches to the
Terraform folder first, so it can be run from anywhere.

| Script | Action |
| --- | --- |
| `./scripts/bootstrap.sh` | One-off: runs `bootstrap/apply.sh` to create the state bucket and `backend.hcl`. |
| `./scripts/init.sh` | `terraform init -backend-config=backend.hcl`; extra flags pass through, e.g. `-upgrade`, `-migrate-state`. Fails with a hint if `backend.hcl` is missing. |
| `./scripts/plan.sh` | `fmt -check`, `validate`, then `plan -out=tfplan` for review. |
| `./scripts/apply.sh` | Applies exactly the saved `tfplan` (refuses if there is none), deletes it, then shows outputs. Terraform rejects the plan if state changed since it was made. |
| `./scripts/output.sh` | `terraform output`. |
| `./scripts/ssh.sh` | SSH as `ubuntu` to the Elastic IP; extra args run as a command. |
| `./scripts/ssm.sh` | Runs the `ssm_session_command` output (no SSH needed). |
| `./scripts/destroy.sh` | `terraform destroy` (interactive). Fails while termination protection is on; set `termination_protection = false`, then plan and apply first. |

### Upgrade notes (December 2026)

- The provider moved from `~> 4.0` to `~> 6.0`; run `./scripts/init.sh -upgrade`.
- State moved from local files to S3; see Remote state above.
- `config_files` and `credentials_files` were removed; the provider uses the standard
  `~/.aws` files through `profile`.
- The numbered scripts (`1-init.sh`, `2-apply.sh`, `3-destroy.sh`, `9-output.sh`) were
  replaced by scripts in `scripts/` (`init.sh`, `plan.sh`, `apply.sh`, ...); plan and
  apply are now separate steps.
- Files were reorganised: `provider.tf` became `versions.tf` + `providers.tf`,
  `main.tf` was folded into `locals.tf` and `compute.tf`, `os-ubuntu.tf` became
  `compute.tf`, security group resources moved to `security.tf`, `output.tf` became `outputs.tf`.
- Renamed for clarity (no state existed yet, so no `moved` blocks are needed): input
  `subnet_a` → `public_subnet`; resources `aws_instance.ubuntu` → `aws_instance.web`,
  `aws_subnet.a` → `aws_subnet.public`, security group `default` → `web` (rules are now
  separate resources). Outputs are now `public_subnet_id`, `web_security_group_id`,
  `web_instance_id`, `web_public_ip`, `web_public_dns`, `web_private_ip` (previously
  `subnet_a_id`, `security_group_default`, `ec2_ubuntu_*`).
- The previous stack (VPC `vpc-06cbadee117066894`, public IP `47.129.174.217`) was
  created from state that is not stored in this directory. Applying here creates a new
  stack. Either import the existing resources (`terraform import` / `import` blocks) or
  build fresh and migrate. Enabling root-volume encryption on an existing instance
  forces a replacement, so back up data first.

## References

- [AWS CLI profiles and configuration files](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html)
- [AWS provider documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [S3 backend (partial configuration)](https://developer.hashicorp.com/terraform/language/backend/s3)
- [Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html)
- [Data Lifecycle Manager](https://docs.aws.amazon.com/ebs/latest/userguide/snapshot-lifecycle.html)
