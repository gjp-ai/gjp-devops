#!/usr/bin/env bash
# Install Terraform via HashiCorp's official Homebrew tap.
# Usage from repository root: bash common/cli/mac-os/cloud/terraform/install.sh
# Docs: https://developer.hashicorp.com/terraform/install

source "$(dirname "$0")/../../lib/common.sh"

FORMULA='hashicorp/tap/terraform'

main() {
	local brew_bin

	require_macos
	require_homebrew
	brew_bin=$(brew_bin_path)

	if "$brew_bin" list --formula --full-name | grep -x "$FORMULA" >/dev/null; then
		log 'Terraform is already installed; use update.sh to upgrade it.'
		terraform version
		exit 0
	fi

	# homebrew-core's old "terraform" formula is stuck at 1.5.7 and conflicts with the tap.
	if "$brew_bin" list --formula --full-name | grep -x 'terraform' >/dev/null; then
		fail 'Old homebrew-core Terraform found. Run "brew uninstall terraform" first.'
	fi

	log 'Adding the HashiCorp Homebrew tap...'
	"$brew_bin" tap hashicorp/tap

	log 'Installing Terraform via Homebrew...'
	"$brew_bin" install "$FORMULA"

	log 'Terraform installed successfully.'
	terraform version
}

main "$@"
