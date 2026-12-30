#!/bin/sh
# Install the code-guard-maker skill without cloning this repo first (POSIX).
#
# Downloads the repo archive from GitHub into a temporary directory, runs
# install.sh from there with any forwarded arguments, then removes the
# temporary directory on every exit path (success, failure, interrupt).
# Nothing is left behind except the installed skill.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.sh | bash -s --
#   curl -fsSL https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.sh | bash -s -- codex --global
#
# All arguments after `--` are forwarded to install.sh, e.g. a harness,
# `--global`, `--project <dir>`, `--force`, `--dry-run`. With no arguments
# it runs install.sh in auto mode.
#
# Options: CODE_GUARD_MAKER_ARCHIVE_URL=<url-or-local-zip>
#   (default: the GitHub master archive)
# Requires curl or wget, and unzip or python3 to extract the archive.
# Exits with the installer's exit code.
set -eu

archive_url=${CODE_GUARD_MAKER_ARCHIVE_URL:-https://github.com/vodkavn/code-guard-maker/archive/refs/heads/master.zip}

work_dir=$(mktemp -d)
# Downloaded archive and extraction live only in $work_dir; remove it on every
# exit path (success, failure, interrupt), never just on the happy path.
cleanup() {
	rm -rf "$work_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

zip_path="$work_dir/code-guard-maker.zip"
if [ -f "$archive_url" ]; then
	cp -- "$archive_url" "$zip_path"
elif command -v curl >/dev/null 2>&1; then
	curl -fsSL -- "$archive_url" -o "$zip_path"
elif command -v wget >/dev/null 2>&1; then
	wget -qO "$zip_path" -- "$archive_url"
else
	echo "install-remote.sh: need curl or wget to download $archive_url" >&2
	exit 1
fi

extract_dir="$work_dir/extract"
mkdir -p "$extract_dir"
if command -v unzip >/dev/null 2>&1; then
	unzip -q "$zip_path" -d "$extract_dir"
elif command -v python3 >/dev/null 2>&1; then
	python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$zip_path" "$extract_dir"
else
	echo "install-remote.sh: need unzip or python3 to extract the archive" >&2
	exit 1
fi

# The archive wraps everything in code-guard-maker-<branch>/; pick the
# shallowest install.sh so a nested copy can never win.
installer=$(find "$extract_dir" -name install.sh -type f | awk '{ print length, $0 }' | sort -n | head -n 1 | cut -d' ' -f2-)
if [ -z "$installer" ]; then
	echo "install-remote.sh: install.sh not found in downloaded archive: $archive_url" >&2
	exit 1
fi

status=0
sh "$installer" "$@" || status=$?
exit "$status"
