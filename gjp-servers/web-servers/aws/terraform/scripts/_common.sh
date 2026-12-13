#!/usr/bin/env bash
# Shared setup for the scripts in this folder (sourced, not run directly).
set -euo pipefail
# Always run from the Terraform folder (the parent of scripts/).
cd "$(dirname "${BASH_SOURCE[0]}")/.."
