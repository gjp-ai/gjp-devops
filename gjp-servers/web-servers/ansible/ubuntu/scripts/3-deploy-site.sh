#!/usr/bin/env bash
# Step 3: copy the website files and Nginx site config, remove the default site, enable the site.
# Usage: ./scripts/3-deploy-site.sh            # apply
#        ./scripts/3-deploy-site.sh --check    # dry run, shows what would change
source "$(dirname "$0")/_common.sh"

ansible-playbook playbook/3-deploy-site.yml --diff "$@"
