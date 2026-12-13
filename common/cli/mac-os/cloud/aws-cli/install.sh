#!/usr/bin/env bash
# Install AWS CLI v2 if absent. Use update.sh to upgrade an existing installation.

source "$(dirname "$0")/../../lib/common.sh"

main() {
	require_macos

	if command -v aws >/dev/null 2>&1; then
		log 'AWS CLI is already installed; use update.sh to upgrade it.'
		aws --version
		return
	fi

	# Reuse the official package download, cleanup and verification in update.sh.
	bash "$(dirname "$0")/update.sh"
}

main "$@"
