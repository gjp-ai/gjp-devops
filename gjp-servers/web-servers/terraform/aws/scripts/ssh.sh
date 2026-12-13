#!/usr/bin/env bash
# SSH to the server as ubuntu. Extra args go to ssh, e.g. ./scripts/ssh.sh uptime
source "$(dirname "$0")/_common.sh"

ip=$(terraform output -raw web_public_ip)
ssh "ubuntu@${ip}" "$@"
