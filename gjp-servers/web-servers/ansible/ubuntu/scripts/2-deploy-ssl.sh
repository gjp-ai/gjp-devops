#!/usr/bin/env bash
# Step 2: copy the SSL cert and key, then reload Nginx.
# Usage: ./scripts/2-deploy-ssl.sh            # apply
#        ./scripts/2-deploy-ssl.sh --check    # dry run, shows what would change
source "$(dirname "$0")/_common.sh"

ansible-playbook playbook/2-deploy-ssl.yml --diff "$@"
