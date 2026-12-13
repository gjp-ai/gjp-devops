#!/usr/bin/env bash
# Delete everything in this stack (the S3 state bucket is kept).
# Prod has termination protection: set termination_protection = false in
# terraform.tfvars, then ./scripts/plan.sh and ./scripts/apply.sh first.
source "$(dirname "$0")/_common.sh"

terraform destroy
