#!/usr/bin/env bash
# Download the providers. Run once, and again after changing versions.tf.
# Extra flags are passed through, e.g. ./scripts/init.sh -upgrade
source "$(dirname "$0")/_common.sh"

terraform init "$@"
