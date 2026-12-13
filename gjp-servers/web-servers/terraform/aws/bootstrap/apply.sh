#!/usr/bin/env bash
# Create/update the state bucket and generate the backend files.
# First run: local state -> bucket created -> backend.tf generated -> state moved to S3.
set -euo pipefail
cd "$(dirname "$0")"

terraform init
terraform apply

if [[ -f backend.tf && -f terraform.tfstate ]]; then
  echo "Moving bootstrap state into S3..."
  terraform init -migrate-state -force-copy
  # Keep the old local copy out of the way (gitignored) instead of deleting it.
  mv terraform.tfstate terraform.tfstate.migrated
fi
