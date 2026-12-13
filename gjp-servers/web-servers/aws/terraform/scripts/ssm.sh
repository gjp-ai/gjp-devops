#!/usr/bin/env bash
# Open a shell on the server with SSM Session Manager (no SSH or open port needed).
source "$(dirname "$0")/_common.sh"

eval "$(terraform output -raw ssm_session_command)"
