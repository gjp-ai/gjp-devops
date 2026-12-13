#!/usr/bin/env bash
# Shared setup for the scripts in this folder (sourced, not run directly).
set -euo pipefail
# Always run from the Ansible folder (the parent of scripts/), so ansible.cfg is used.
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v ansible-playbook >/dev/null 2>&1; then
  echo "Ansible is not installed. Install it with:  brew install ansible" >&2
  exit 1
fi
