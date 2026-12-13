#!/usr/bin/env bash
# First-time setup: check everything, create the server, wait until SSH works.
# Usage: ./scripts/create.sh
# Safe to re-run: if the server already exists, it stops and tells you what to use instead.
source "$(dirname "$0")/_common.sh"

step() { printf '\n==> %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

step "1/6 Checking tools"
command -v terraform >/dev/null || fail "terraform not found. Install it: brew install terraform"
command -v curl >/dev/null      || fail "curl not found."
echo "terraform $(terraform version | head -1 | awk '{print $2}')"

step "2/6 Checking the SSH public key"
key_path=$(awk -F'"' '/^public_key_path/ {print $2}' terraform.tfvars)
key_file="${key_path/#\~/$HOME}"
[[ -f "$key_file" ]] || fail "SSH public key $key_path not found. Create one: ssh-keygen -t ed25519, then set public_key_path in terraform.tfvars."
echo "Using $key_path"

step "3/6 Checking the Vultr API key"
code=$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer ${VULTR_API_KEY}" https://api.vultr.com/v2/account)
case "$code" in
  200) echo "API key OK" ;;
  401|403) fail "Vultr rejected the API key (HTTP $code). Add your current IP ($(curl -s https://checkip.amazonaws.com)) under Access Control at https://my.vultr.com/settings/#settingsapi" ;;
  *) fail "Could not reach the Vultr API (HTTP $code). Check your internet connection." ;;
esac

step "4/6 Preparing Terraform"
terraform init -input=false >/dev/null
echo "Providers ready"
if terraform state list 2>/dev/null | grep -q '^vultr_instance.web$'; then
  echo
  echo "The server already exists ($(terraform output -raw server_ipv4 2>/dev/null))."
  echo "Use ./scripts/plan.sh and ./scripts/apply.sh for changes, ./scripts/output.sh to see details."
  exit 0
fi

step "5/6 Planning"
terraform fmt -check >/dev/null || fail "Terraform files are not formatted. Run: terraform fmt"
terraform validate >/dev/null
terraform plan -input=false -out=tfplan
echo
read -r -p "Create the server as shown above (billing starts now, ~\$5/month)? Type 'yes': " answer
if [[ "$answer" != "yes" ]]; then
  rm -f tfplan
  echo "Cancelled. Nothing was created."
  exit 1
fi
terraform apply tfplan
rm -f tfplan

step "6/6 Waiting for SSH"
ip=$(terraform output -raw server_ipv4)
for i in $(seq 1 36); do   # up to 3 minutes
  if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new \
       "root@${ip}" true 2>/dev/null; then
    echo "SSH is ready."
    break
  fi
  [[ $i -eq 36 ]] && fail "SSH not reachable after 3 minutes. Try ./scripts/ssh.sh later, or use View Console in the Vultr website."
  sleep 5
done

echo
echo "Server created:"
echo "  IPv4:   ${ip}"
echo "  IPv6:   $(terraform output -raw server_ipv6)"
echo "  SSH:    ./scripts/ssh.sh"
echo "  Ansible inventory line:"
echo "    $(terraform output -raw ansible_inventory)"
echo
echo "Next: run your Ansible playbooks against ${ip}."
