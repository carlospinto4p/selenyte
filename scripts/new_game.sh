#!/usr/bin/env bash
# Makes a new game from starter/, with the newest version of Selenyte in it.
#
#   scripts/new_game.sh <new folder> "<name of the game>"
set -euo pipefail

usage='usage: new_game.sh <new folder> "<name of the game>"'
game=$(realpath -m "${1:?$usage}")
name=${2:?$usage}
here=$(realpath "$(dirname "$0")/..")
[ ! -e "$game" ] || { echo "$game already exists." >&2; exit 2; }
[[ $name != *[\"\\]* ]] || { echo 'The name cannot have " or \ in it.' >&2; exit 2; }

# shellcheck source=scripts/version.sh
source "$here/scripts/version.sh"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
extract_version "$(newest_version)" starter "$work"
mkdir -p "$(dirname "$game")"
cp -r "$work/starter" "$game"
for file in project.godot README.md CLAUDE.md AGENTS.md; do
  text=$(<"$game/$file")
  printf '%s\n' "${text//GAME_NAME/"$name"}" >"$game/$file"
done
git -C "$game" init --quiet --initial-branch=main
"$here/scripts/update_game.sh" "$game" --apply >"$work/log" || { cat "$work/log"; exit 1; }
echo "Made $name in $game. Nothing is committed yet."
