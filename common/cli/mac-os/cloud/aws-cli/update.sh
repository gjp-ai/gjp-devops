#!/usr/bin/env bash
# Install/update AWS CLI v2 using the official macOS package (requires sudo).
# Usage from repository root: bash common/cli/mac-os/cloud/aws-cli/update.sh
# Docs: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
# Existing AWS profiles in ~/.aws are preserved.

source "$(dirname "$0")/../../lib/common.sh"

package_dir=''
cleanup() {
	if [[ -n "$package_dir" ]]; then
		rm -rf "$package_dir"
	fi
}
trap cleanup EXIT

main() {
	local brew_bin aws_prefix
	require_macos

	# Keep Homebrew-managed installations under Homebrew instead of installing
	# a competing copy at /usr/local/bin/aws.
	if brew_bin=$(brew_bin_path); then
		if HOMEBREW_NO_AUTO_UPDATE=1 "$brew_bin" list --versions awscli >/dev/null 2>&1; then
			log 'Updating Homebrew-managed AWS CLI...'
			"$brew_bin" upgrade awscli
			aws_prefix=$("$brew_bin" --prefix awscli)
			"$aws_prefix/bin/aws" --version
			return
		fi
	fi

	if command -v aws >/dev/null 2>&1; then
		log 'Current AWS CLI version:'
		aws --version
	fi

	package_dir=$(mktemp -d "${TMPDIR:-/tmp}/aws-cli-update.XXXXXX")
	log 'Downloading the official AWS CLI v2 macOS installer...'
	curl --fail --location --show-error \
		'https://awscli.amazonaws.com/AWSCLIV2.pkg' \
		--output "$package_dir/AWSCLIV2.pkg"

	log 'Installing AWS CLI v2; macOS may request your administrator password...'
	sudo /usr/sbin/installer -pkg "$package_dir/AWSCLIV2.pkg" -target /

	log 'Installed AWS CLI version:'
	/usr/local/bin/aws --version
	log 'AWS CLI updated. Existing profiles in ~/.aws are preserved.'
}

main "$@"
