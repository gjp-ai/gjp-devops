#!/usr/bin/env bash
# Show the server's IP, instance ID and SSH/SSM commands.
source "$(dirname "$0")/_common.sh"

terraform output
