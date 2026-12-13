# Vultr web server (Terraform)

Creates the infrastructure for one web server in Vultr Singapore (`sgp`), about
**$5/month**. Terraform only creates the server; all software (Nginx, users,
hardening, your React site) is installed afterwards with Ansible.

What Terraform creates:

- `vc2-1c-1gb` instance (1 vCPU, 1 GB RAM, 25 GB SSD, 1 TB transfer) running
  Ubuntu 26.04 LTS, with public IPv4 + IPv6
- Your SSH public key, installed for `root`
- A Vultr firewall: HTTP/HTTPS open to everyone, SSH only from your laptop's IP
  (and `team_ips`)

## Prerequisites

- Terraform `>= 1.10` (`brew install terraform`)
- A Vultr API key: [my.vultr.com → Account → API](https://my.vultr.com/settings/#settingsapi).
  Enable it, and add your current public IP under **Access Control** (Vultr only
  accepts API calls from allowed IPs). Store it as described below.
- An SSH public key at `public_key_path` in `terraform.tfvars` (default `~/.ssh/id_rsa.pub`)

## Store the Vultr API key (macOS)

Terraform reads the key from the `VULTR_API_KEY` environment variable. Never put
the key in a file inside this repo.

**Recommended: macOS Keychain** (encrypted, nothing in plain text). Run once:

```bash
security add-generic-password -a "$USER" -s vultr-api-key -w
# paste the key at the prompt (it is not shown)
```

That's all: the scripts in `scripts/` load it from the Keychain automatically
when `VULTR_API_KEY` is not set. macOS may ask once to allow access; choose
**Always Allow**.

To also have it in every new terminal (for running `terraform` directly), add
this line to `~/.zshrc`, then open a new terminal or run `source ~/.zshrc`:

```bash
export VULTR_API_KEY="$(security find-generic-password -a "$USER" -s vultr-api-key -w 2>/dev/null)"
```

| Task | Command |
| --- | --- |
| Check it is stored | `security find-generic-password -a "$USER" -s vultr-api-key` |
| Replace the key | `security add-generic-password -U -a "$USER" -s vultr-api-key -w` |
| Delete the key | `security delete-generic-password -a "$USER" -s vultr-api-key` |

**Quick alternative: one terminal only** (gone when the window closes):

```bash
export VULTR_API_KEY=xxxxxxxx
```

Avoid writing `export VULTR_API_KEY=xxxxxxxx` directly into `~/.zshrc`: that stores
the key in plain text in your home folder.

## Create the server

First time, run one script (from anywhere):

```bash
./scripts/create.sh
```

It checks Terraform, your SSH key and the Vultr API key (including the IP access
list), shows the plan, asks you to type `yes`, creates the server, waits until SSH
works, and prints the IP and the Ansible inventory line. If the server already
exists it just says so and stops, so it is safe to re-run.

The same thing step by step:

```bash
./scripts/init.sh      # one-off: downloads the Vultr provider
./scripts/plan.sh      # shows what will be created; read it
./scripts/apply.sh     # creates exactly what the plan showed, then prints the outputs
```

The server is ready for Ansible about a minute after `apply` finishes.

## Hand over to Ansible

`./scripts/output.sh` prints an inventory line, for example:

```
ansible_inventory = "gjp-web-prod-web ansible_host=203.0.113.10 ansible_user=root"
```

Add it to your Ansible inventory, then check connectivity:

```bash
ansible all -i "203.0.113.10," -u root -m ping
```

Vultr images allow root login (with your key, and with the generated root
password shown in the Vultr console). Your first Ansible playbook should create
an admin user and disable root and password SSH login.

## Scripts

| Script | What it does |
| --- | --- |
| `./scripts/create.sh` | First time: checks, plan, confirm, create, wait for SSH, print IP and inventory line |
| `./scripts/init.sh` | `terraform init` (extra flags pass through, e.g. `./scripts/init.sh -upgrade`) |
| `./scripts/plan.sh` | Format check, validate, and save a plan to `tfplan` |
| `./scripts/apply.sh` | Applies the saved `tfplan` (refuses if there is none), then shows outputs |
| `./scripts/output.sh` | Shows IPs, SSH command, Ansible inventory line and monthly cost |
| `./scripts/ssh.sh [command]` | SSH in as `root`, or run one command |
| `./scripts/destroy.sh` | Deletes the server, firewall and SSH key (stops billing) |

All scripts get `VULTR_API_KEY` from the environment or the macOS Keychain, and
switch to this folder first, so they work from any directory.

## SSH access and when your IP changes

Your laptop's current public IP is added to the server's firewall on every
`./scripts/plan.sh` (`ssh_from_current_ip = true`). For fixed IPs, add them to
`team_ips`. `./scripts/output.sh` shows what is allowed (`ssh_allowed_cidrs`).

Two different things check your IP:

| What | Controls | Fixed by |
| --- | --- | --- |
| Server firewall (port 22) | SSH and Ansible to the server | Terraform (step 2 below) |
| Vultr API key Access Control | Terraform calls to `api.vultr.com` | Vultr website (step 1 below) |

Terraform never connects to the server over SSH; it only calls the Vultr API. So a
changed IP can never lock Terraform out of fixing the firewall.

**When your IP changes** (new network, new ISP lease), SSH and Ansible stop
working. To fix it:

1. **Allow the new IP for the API key** (only needed if Terraform reports
   "unauthorized"): log in at [my.vultr.com → Account → API](https://my.vultr.com/settings/#settingsapi)
   and add the new IP under **Access Control**. The website login itself is not
   IP-restricted. You can remove the old IP there too.
2. **Update the server firewall**:
   ```bash
   ./scripts/plan.sh     # shows the old SSH rule removed and the new one added; nothing else
   ./scripts/apply.sh
   ```
3. **Check**: `./scripts/ssh.sh uptime`

Last resort if SSH still fails: open the server in the Vultr website and use
**View Console**, which works without SSH.

## Cost

All settings that change the bill are in the **Cost** block at the end of
`terraform.tfvars`. `./scripts/output.sh` shows the live list price from the
Vultr API (`plan_monthly_cost_usd`, `estimated_monthly_cost_usd`).

| Item | Setting | Current value | USD/month |
| --- | --- | --- | --- |
| Server, incl. public IPv4, 25 GB SSD, 1 TB transfer | `plan` | `vc2-1c-1gb` | ~5 |
| Automatic backups | `backups` | off | +20% (~1) when on |
| IPv6 | `enable_ipv6` | on | free |
| Firewall, SSH key | n/a | n/a | free |
| **Total** | | | **~5 (~6 with backups)** |

Vultr bills hourly while the server exists, even when it is powered off; only
`./scripts/destroy.sh` stops the charge. Transfer beyond 1 TB/month is billed
extra. Confirm current prices at [vultr.com/pricing](https://www.vultr.com/pricing/).

## State

Terraform's state (`terraform.tfstate`) is kept locally in this folder and is
gitignored. It maps this code to the real server, so back it up (for example to a
private cloud drive). If it is lost, the server keeps running; re-attach it with
`terraform import vultr_instance.web <instance-id>` (and the same for the
firewall and SSH key), or delete it in the Vultr console and apply again.

Commit `.terraform.lock.hcl` after `./scripts/init.sh`; never commit `*.tfstate`
or `tfplan`.

## Layout

```
vultr/terraform/
├── README.md
├── terraform.tfvars        <- the only file you normally edit (Cost block at the end)
├── variables.tf            inputs, defaults, validation
├── providers.tf            Terraform + provider versions, Vultr provider (key from VULTR_API_KEY)
├── locals.tf               naming, SSH key, combined SSH CIDR list
├── firewall.tf             firewall group and rules, current-IP lookup
├── server.tf               OS/plan lookups, SSH key, instance
├── outputs.tf              IPs, SSH command, Ansible inventory line, monthly cost
└── scripts/                run these; each is a few lines
    ├── create.sh           first-time setup in one go
    ├── init.sh  plan.sh  apply.sh  output.sh  ssh.sh  destroy.sh
    └── _common.sh          shared checks (sourced by the others)
```

Terraform only reads `.tf` files in this folder itself, which is why they stay at
the top level.
