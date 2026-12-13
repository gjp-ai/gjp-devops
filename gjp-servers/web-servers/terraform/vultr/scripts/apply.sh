#!/usr/bin/env bash
# Apply exactly the plan saved by ./scripts/plan.sh.
source "$(dirname "$0")/_common.sh"

if [[ ! -f tfplan ]]; then
  echo "No tfplan found. Run ./scripts/plan.sh first." >&2
  exit 1
fi

terraform apply tfplan
rm -f tfplan
echo
terraform output
