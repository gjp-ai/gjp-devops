#!/usr/bin/env bash
# Update Terraform to the latest version via HashiCorp's Homebrew tap.
# Usage from repository root: bash common/cli/mac-os/cloud/terraform/update.sh

source "$(dirname "$0")/../../lib/common.sh"

FORMULA='hashicorp/tap/terraform'

main() {
	local brew_bin

	require_macos
	require_homebrew
	brew_bin=$(brew_bin_path)

	if ! "$brew_bin" list --formula --full-name | grep -x "$FORMULA" >/dev/null; then
		fail 'Terraform (hashicorp/tap) is not installed. Run install.sh first.'
	fi

	log 'Current Terraform version:'
	terraform version

	log 'Updating Terraform via Homebrew...'
	"$brew_bin" update
	"$brew_bin" upgrade "$FORMULA" || log 'Terraform is already up to date.'

	log 'Terraform updated successfully.'
	terraform version
}

main "$@"
