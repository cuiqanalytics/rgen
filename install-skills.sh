#!/bin/sh
# install-skills.sh — install the rgen Claude Code skill.
#
# Copies skills/rgen into your Claude skills directory
# (~/.claude/skills by default, or $CLAUDE_CONFIG_DIR/skills). Any existing
# copy is moved to a sibling folder, <skills dir>/../skill-backups/<name>-<timestamp>,
# before it is replaced. Backups must stay out of the skills folder: Claude Code
# loads every folder there, so a backup would show up as a second, stale skill.
# The 3 most recent backups are kept.
#
# Usage:
#   ./install-skills.sh            install into the default location
#   ./install-skills.sh DIR        install into DIR/<skill>
#   ./install-skills.sh --uninstall remove the installed rgen skill
set -eu

here=$(cd "$(dirname "$0")" && pwd)
src="$here/skills"

skills="rgen"

# Resolve target skills directory.
if [ "${1:-}" = "--uninstall" ]; then
	uninstall=1
	shift
else
	uninstall=0
fi

if [ $# -ge 1 ]; then
	dest="$1"
else
	config="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
	dest="$config/skills"
fi

if [ "$uninstall" = "1" ]; then
	for s in $skills; do
		if [ -e "$dest/$s" ]; then
			rm -rf "$dest/$s"
			echo "removed $dest/$s"
		else
			echo "not installed: $dest/$s"
		fi
	done
	exit 0
fi

if [ ! -d "$src/rgen" ]; then
	echo "error: skills/ not found next to this script ($src)" >&2
	exit 1
fi

mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
backups="$(dirname "$dest")/skill-backups"
stamp=$(date +%Y%m%d%H%M%S)

for s in $skills; do
	# Earlier versions of this script left <name>.bak-<timestamp> inside the skills
	# folder, where Claude Code loads them as extra skills. Move them out.
	for old in "$dest/$s".bak-*; do
		[ -e "$old" ] || continue
		mkdir -p "$backups"
		mv "$old" "$backups/$s-${old##*.bak-}"
		echo "moved old backup $(basename "$old") -> $backups/"
	done
	if [ -e "$dest/$s" ]; then
		mkdir -p "$backups"
		mv "$dest/$s" "$backups/$s-$stamp"
		echo "backed up existing $s -> $backups/$s-$stamp"
	fi
	cp -R "$src/$s" "$dest/$s"
	echo "installed $s -> $dest/$s"
	# keep the 3 most recent backups of this skill (names sort by timestamp)
	if [ -d "$backups" ]; then
		ls -1d "$backups/$s"-[0-9]* 2>/dev/null | sort -r | tail -n +4 | while IFS= read -r stale; do
			rm -rf "$stale"
		done
	fi
done

echo
echo "Done. Restart Claude Code (or run /doctor) so it picks up the new skills."
