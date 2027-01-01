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
version=$(newest_version)
extract_version "$version" starter "$work"
# What a game shares with this repository, so that there is one copy of it here.
for shared in .pre-commit-scripts scripts/changelog-add.sh .claude/settings.json; do
  extract_version "$version" "$shared" "$work/starter"
done
mkdir -p "$(dirname "$game")"
cp -r "$work/starter" "$game"
for file in project.godot {README,CLAUDE,AGENTS,changelog,backlog,roadmap}.md; do
  text=$(<"$game/$file")
  printf '%s\n' "${text//GAME_NAME/"$name"}" >"$game/$file"
done
"$game/scripts/changelog-add.sh" --file "$game/changelog.md" \
  "$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$game/project.godot")" \
  >/dev/null <<<"- Started from Selenyte $version."
git -C "$game" init --quiet --initial-branch=main
"$here/scripts/update_game.sh" "$game" --apply >"$work/log" || { cat "$work/log"; exit 1; }
echo "Made $name in $game. Nothing is committed yet."
# A game without its checks still works, so a failure here does not stop.
env -C "$game" uvx pre-commit@4.6.2 install >"$work/log" 2>&1 || {
  cat "$work/log"
  echo "The checks at each commit are not on. In $game, run: uvx pre-commit@4.6.2 install"
}
