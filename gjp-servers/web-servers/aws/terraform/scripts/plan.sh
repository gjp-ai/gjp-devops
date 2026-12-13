#!/usr/bin/env bash
# Check the code and show what will change. Saves the plan to tfplan for ./scripts/apply.sh.
source "$(dirname "$0")/_common.sh"

terraform fmt -check
terraform validate
terraform plan -out=tfplan
echo
echo "Review the plan above, then run ./scripts/apply.sh"
