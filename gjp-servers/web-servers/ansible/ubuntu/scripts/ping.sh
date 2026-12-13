#!/usr/bin/env bash
# Check Ansible can log in to the server.
# Usage: ./scripts/ping.sh
source "$(dirname "$0")/_common.sh"

ansible web -m ping
