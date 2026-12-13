#!/usr/bin/env bash
# Step 1: install Nginx and start it.
# Usage: ./scripts/1-install-nginx.sh            # apply
#        ./scripts/1-install-nginx.sh --check    # dry run, shows what would change
source "$(dirname "$0")/_common.sh"

ansible-playbook playbook/1-install-nginx.yml --diff "$@"
