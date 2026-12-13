#!/usr/bin/env bash
# Connect Terraform to the S3 state backend and download providers.
# Extra flags are passed through, e.g. ./scripts/init.sh -upgrade
source "$(dirname "$0")/_common.sh"

if [[ ! -f backend.hcl ]]; then
  echo "backend.hcl not found. Run ./scripts/bootstrap.sh first." >&2
  exit 1
fi

terraform init -backend-config=backend.hcl "$@"
