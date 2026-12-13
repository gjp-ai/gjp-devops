#!/usr/bin/env bash
# SSH to the server as root (key-based). Extra args go to ssh, e.g. ./scripts/ssh.sh uptime
source "$(dirname "$0")/_common.sh"

ip=$(terraform output -raw server_ipv4)
ssh "root@${ip}" "$@"
