#!/usr/bin/env bash
# Shared setup for the scripts in this folder (sourced, not run directly).
set -euo pipefail
# Always run from the Terraform folder (the parent of scripts/).
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Use VULTR_API_KEY from the environment; otherwise read it from the macOS
# Keychain item "vultr-api-key" (see README.md "Store the Vultr API key").
if [[ -z "${VULTR_API_KEY:-}" ]] && command -v security >/dev/null 2>&1; then
  VULTR_API_KEY="$(security find-generic-password -a "$USER" -s vultr-api-key -w 2>/dev/null || true)"
  export VULTR_API_KEY
fi

if [[ -z "${VULTR_API_KEY:-}" ]]; then
  echo "VULTR_API_KEY is not set and not found in the macOS Keychain." >&2
  echo "Save it once with:  security add-generic-password -a \"\$USER\" -s vultr-api-key -w" >&2
  echo "See README.md \"Store the Vultr API key\"." >&2
  exit 1
fi
