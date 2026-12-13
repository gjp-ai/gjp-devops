#!/usr/bin/env bash
# Uninstall Terraform installed via Homebrew.
# Keeps ~/.terraform.d (CLI config, credentials, plugin cache) and all project state files.
# The hashicorp/tap is left in place in case other HashiCorp tools use it.

source "$(dirname "$0")/../../lib/common.sh"

FORMULA='hashicorp/tap/terraform'

main() {
	local brew_bin

	require_macos
	require_homebrew
	brew_bin=$(brew_bin_path)

	if "$brew_bin" list --formula --full-name | grep -x "$FORMULA" >/dev/null; then
		log 'Uninstalling Terraform (hashicorp/tap) via Homebrew...'
		"$brew_bin" uninstall "$FORMULA"
	elif "$brew_bin" list --formula --full-name | grep -x 'terraform' >/dev/null; then
		log 'Uninstalling old homebrew-core Terraform via Homebrew...'
		"$brew_bin" uninstall terraform
	else
		log 'Terraform is not installed via Homebrew.'
	fi

	log 'Terraform uninstalled. ~/.terraform.d is preserved.'
	hash -r
	if command -v terraform >/dev/null 2>&1; then
		log "Another Terraform remains at $(command -v terraform); remove it manually."
	fi
}

main "$@"
