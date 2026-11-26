#!/usr/bin/env bash
# Links the harness-specific files kept in ~/.agents into each CLI's config dir.
# Safe to re-run. Refuses to replace anything that is not already a symlink.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

link() {
	local src="$here/$1" dst="$2"
	if [[ ! -e "$src" ]]; then
		echo "missing source: $src" >&2
		exit 1
	fi
	if [[ -e "$dst" && ! -L "$dst" ]]; then
		echo "refusing to replace $dst (not a symlink); move it away first" >&2
		exit 1
	fi
	mkdir -p "$(dirname "$dst")"
	ln -sfn "$src" "$dst"
	echo "$dst -> $src"
}

# Vibe: subagents only load from ~/.vibe/agents (skills come from ~/.agents/skills directly)
link vibe/agents/reviewer.toml "$HOME/.vibe/agents/reviewer.toml"

# opencode
link opencode/agents/reviewer.md "$HOME/.config/opencode/agents/reviewer.md"
link opencode/commands/review.md "$HOME/.config/opencode/commands/review.md"
link opencode/commands/review-fix.md "$HOME/.config/opencode/commands/review-fix.md"

# Claude Code
link skills/review "$HOME/.claude/skills/review"
link skills/review-fix "$HOME/.claude/skills/review-fix"
