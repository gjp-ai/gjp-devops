#!/usr/bin/env bash
# One-off: create the S3 state bucket and write backend.hcl (see bootstrap/main.tf).
source "$(dirname "$0")/_common.sh"

bootstrap/apply.sh
