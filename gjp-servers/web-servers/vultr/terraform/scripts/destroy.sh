#!/usr/bin/env bash
# Delete the server, firewall and SSH key. This stops the billing.
# The server's IP address is released; a new server gets a new IP.
source "$(dirname "$0")/_common.sh"

terraform destroy
