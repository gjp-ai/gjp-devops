#!/usr/bin/env bash
# Any time: copy the Nginx site config again and reload Nginx.
# Usage: ./scripts/update-nginx-conf.sh            # apply
#        ./scripts/update-nginx-conf.sh --check    # dry run, shows what would change
source "$(dirname "$0")/_common.sh"

ansible-playbook playbook/update-nginx-conf.yml --diff "$@"
