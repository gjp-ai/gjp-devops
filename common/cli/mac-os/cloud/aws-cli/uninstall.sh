#!/usr/bin/env bash
# Remove Homebrew AWS CLI and/or the default official macOS installation.
# Preserve ~/.aws (profiles, credentials and configuration).
# Custom installation paths and pip installations must use their own uninstall method.
# Docs: https://docs.aws.amazon.com/cli/latest/userguide/uninstall.html

source "$(dirname "$0")/../../lib/common.sh"

main() {
	local brew_bin link target
	require_macos

	if brew_bin=$(brew_bin_path); then
		if HOMEBREW_NO_AUTO_UPDATE=1 "$brew_bin" list --versions awscli >/dev/null 2>&1; then
			log 'Uninstalling Homebrew-managed AWS CLI...'
			"$brew_bin" uninstall awscli
		fi
	fi

	# Only remove the known official package layout, never an arbitrary PATH entry.
	if [[ -d /usr/local/aws-cli ]]; then
		[[ ! -L /usr/local/aws-cli ]] || fail 'Refusing to remove a symlinked installation directory.'
		[[ -x /usr/local/aws-cli/aws && -x /usr/local/aws-cli/aws_completer ]] || \
			fail 'Unrecognized /usr/local/aws-cli layout; inspect it before uninstalling manually.'

		log 'Removing the official AWS CLI installation (requires sudo)...'
		for link in /usr/local/bin/aws /usr/local/bin/aws_completer; do
			if [[ -L "$link" ]]; then
				target=$(readlink "$link")
				case "$target" in
					/usr/local/aws-cli/*|../aws-cli/*) sudo rm "$link" ;;
				esac
			fi
		done
		sudo rm -rf /usr/local/aws-cli
	fi

	log 'Supported AWS CLI installations removed; ~/.aws is preserved.'
	hash -r
	if command -v aws >/dev/null 2>&1; then
		log "Another AWS CLI installation remains at $(command -v aws); remove it using its original installer."
	fi
}

main "$@"
