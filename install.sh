#!/bin/sh
# Install the code-guard-maker skill into harness skills directories.
#
# Usage:
#   install.sh                              auto mode: project-local for all four
#                                           harnesses, plus global for detected ones
#   install.sh <harness>                    explicit mode: that harness only,
#                                           project-local by default
#   install.sh <harness> --global           explicit global install (verified
#                                           global path, detection not required)
#   options: --project <dir>  --force  --dry-run  -h|--help
#
# Canonical source tree: skills/code-guard-maker/ next to this script.
# Installs copy the tree (never symlink), so Windows checkouts work.
#
# Auto-detection signals (heuristic, chosen here; the paths they probe are the
# Phase-A-verified discovery paths in references/harness-compatibility.md):
#   opencode:    `opencode` on PATH, or directory ~/.config/opencode exists
#   claude:      `claude` on PATH, or directory ~/.claude exists
#   codex:       `codex` on PATH, or directory ~/.codex exists
#                (static config dir, holds ~/.codex/config.toml per Codex docs),
#                or directory ~/.agents/skills exists (verified user scope)
#   antigravity: `antigravity` or `agy` on PATH, or directory ~/.gemini exists
#                (personal scope root per Antigravity docs)
# A global layer whose signals are all absent is skipped with a printed reason.
# An explicit `<harness> --global` installs anyway and prints a warning line.
set -eu

prog=$(basename "$0")
harness=""
scope=""
project_dir="."
force=0
dry_run=0

usage() {
	echo "usage: $prog [opencode|claude|codex|antigravity] [--global|--project <dir>] [--force] [--dry-run]" >&2
	echo "       $prog            auto mode: all four harnesses, project-local plus detected global" >&2
}

die_parse() {
	echo "$prog: $1" >&2
	usage
	exit 2
}

while [ $# -gt 0 ]; do
	case "$1" in
	opencode | claude | codex | antigravity)
		[ -z "$harness" ] || die_parse "harness given twice"
		harness="$1"
		;;
	--global)
		[ -z "$scope" ] || die_parse "--global and --project are mutually exclusive"
		scope="global"
		;;
	--project)
		[ -z "$scope" ] || die_parse "--global and --project are mutually exclusive"
		[ $# -ge 2 ] || die_parse "--project needs a directory"
		scope="project"
		project_dir="$2"
		shift
		;;
	--force)
		force=1
		;;
	--dry-run)
		dry_run=1
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		die_parse "unknown argument: $1"
		;;
	esac
	shift
done

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
src="$repo_root/skills/code-guard-maker"

if [ ! -f "$src/SKILL.md" ]; then
	echo "$prog: canonical skill not found at $src" >&2
	exit 1
fi
src_real=$(CDPATH= cd -- "$src" && pwd -P)

target_for() {
	# $1 harness, $2 scope -> prints target skill directory
	case "$1:$2" in
	opencode:global) echo "$HOME/.config/opencode/skills/code-guard-maker" ;;
	opencode:project) echo "$project_dir/.opencode/skills/code-guard-maker" ;;
	claude:global) echo "$HOME/.claude/skills/code-guard-maker" ;;
	claude:project) echo "$project_dir/.claude/skills/code-guard-maker" ;;
	codex:global) echo "$HOME/.agents/skills/code-guard-maker" ;;
	codex:project) echo "$project_dir/.agents/skills/code-guard-maker" ;;
	antigravity:global) echo "$HOME/.gemini/config/skills/code-guard-maker" ;;
	antigravity:project) echo "$project_dir/.agents/skills/code-guard-maker" ;;
	esac
}

detect_signal() {
	# $1 harness -> prints found signal, returns 1 when nothing fired
	case "$1" in
	opencode)
		if command -v opencode >/dev/null 2>&1; then
			echo "opencode on PATH"
			return 0
		fi
		if [ -d "$HOME/.config/opencode" ]; then
			echo "dir ~/.config/opencode exists"
			return 0
		fi
		;;
	claude)
		if command -v claude >/dev/null 2>&1; then
			echo "claude on PATH"
			return 0
		fi
		if [ -d "$HOME/.claude" ]; then
			echo "dir ~/.claude exists"
			return 0
		fi
		;;
	codex)
		if command -v codex >/dev/null 2>&1; then
			echo "codex on PATH"
			return 0
		fi
		if [ -d "$HOME/.codex" ]; then
			echo "dir ~/.codex exists"
			return 0
		fi
		if [ -d "$HOME/.agents/skills" ]; then
			echo "dir ~/.agents/skills exists"
			return 0
		fi
		;;
	antigravity)
		if command -v antigravity >/dev/null 2>&1; then
			echo "antigravity on PATH"
			return 0
		fi
		if command -v agy >/dev/null 2>&1; then
			echo "agy on PATH"
			return 0
		fi
		if [ -d "$HOME/.gemini" ]; then
			echo "dir ~/.gemini exists"
			return 0
		fi
		;;
	esac
	return 1
}

missing_signal_text() {
	case "$1" in
	opencode) echo "no opencode on PATH and no ~/.config/opencode dir" ;;
	claude) echo "no claude on PATH and no ~/.claude dir" ;;
	codex) echo "no codex on PATH, no ~/.codex dir, and no ~/.agents/skills dir" ;;
	antigravity) echo "no antigravity/agy on PATH and no ~/.gemini dir" ;;
	esac
}

is_same_as_source() {
	# $1 target path; true when it resolves onto (or inside) the canonical tree
	dst_real=$(CDPATH= cd -- "$1" 2>/dev/null && pwd -P) || return 1
	case "$dst_real" in
	"$src_real" | "$src_real"/*) return 0 ;;
	esac
	return 1
}

installed=0
already=0
source_repo=0
skipped=0
refused=0

# install_one <harness> <scope>
# scope = project | global. Global scope: caller decided detection policy
# (auto = detected only; explicit --global = install anyway with warning).
install_one() {
	dst=$(target_for "$1" "$2")
	label="$1/$2"

	signal=""
	if [ "$2" = "global" ]; then
		if signal=$(detect_signal "$1"); then
			:
		elif [ -n "$harness" ]; then
			echo "$label: warning->not detected ($(missing_signal_text "$1")); installing to verified global path anyway -> $dst"
		else
			echo "$label: skipped->not detected: $(missing_signal_text "$1")"
			skipped=$((skipped + 1))
			return 0
		fi
	fi

	if [ -e "$dst" ] && is_same_as_source "$dst"; then
		echo "$label: source-repo->adapters already in place -> $dst"
		source_repo=$((source_repo + 1))
		return 0
	fi

	if [ "$dry_run" = "1" ]; then
		if [ -e "$dst" ] && diff -qr "$src" "$dst" >/dev/null 2>&1; then
			echo "$label: would-skip->already installed (identical) -> $dst"
			already=$((already + 1))
		elif [ -e "$dst" ] && [ "$force" != "1" ]; then
			echo "$label: would-refuse->existing target differs (use --force) -> $dst"
			refused=$((refused + 1))
		elif [ -e "$dst" ]; then
			echo "$label: would-install->replace existing (--force) -> $dst"
			installed=$((installed + 1))
		else
			echo "$label: would-install-> $dst"
			installed=$((installed + 1))
		fi
		return 0
	fi

	if [ -e "$dst" ]; then
		if diff -qr "$src" "$dst" >/dev/null 2>&1; then
			echo "$label: already->identical install present -> $dst"
			already=$((already + 1))
			return 0
		fi
		if [ "$force" != "1" ]; then
			echo "$label: refused->existing target differs from canonical tree (use --force) -> $dst" >&2
			refused=$((refused + 1))
			return 0
		fi
		rm -rf "$dst"
	fi

	mkdir -p "$(dirname -- "$dst")"
	cp -R "$src" "$dst"
	if [ "$2" = "global" ] && [ -n "$signal" ]; then
		echo "$label: installed->detected ($signal) -> $dst"
	else
		echo "$label: installed-> $dst"
	fi
	installed=$((installed + 1))
}

if [ -n "$harness" ]; then
	# Explicit mode: one harness, one layer.
	if [ -z "$scope" ]; then scope="project"; fi
	install_one "$harness" "$scope"
else
	# Auto mode: project-local for all four, global only when detected.
	if [ "$scope" = "global" ]; then
		die_parse "--global needs an explicit harness (auto mode installs detected globals only)"
	fi
	for h in opencode claude codex antigravity; do
		install_one "$h" project
	done
	for h in opencode claude codex antigravity; do
		install_one "$h" global
	done
fi

echo "summary: installed=$installed already=$already source-repo=$source_repo skipped=$skipped refused=$refused"
if [ "$dry_run" = "1" ]; then
	echo "dry-run: no files written"
fi
[ "$refused" = "0" ]
