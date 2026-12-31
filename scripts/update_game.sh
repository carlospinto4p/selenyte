#!/usr/bin/env bash
# Puts a version of Selenyte into a game, in its addons/selenyte/ folder.
#
#   scripts/update_game.sh <game folder> [version] [--apply]
#
# Without --apply it only shows what would change. Without a version it takes the
# newest one that is committed here. What the game changed in that folder is lost.
set -euo pipefail

usage="usage: update_game.sh <game folder> [version] [--apply]"
apply=no
places=()
for argument in "$@"; do
  if [ "$argument" = --apply ]; then apply=yes; else places+=("$argument"); fi
done
game=$(realpath -e "${places[0]:?$usage}")
here=$(realpath "$(dirname "$0")/..")
[ -f "$game/project.godot" ] || { echo "$game is not a Godot project." >&2; exit 2; }
[ "$game" != "$here" ] || { echo "That is Selenyte itself." >&2; exit 2; }

# shellcheck source=scripts/version.sh
source "$here/scripts/version.sh"
version=${places[1]:-$(newest_version)}
version=${version#v}
target=$game/addons/selenyte
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

extract_version "$version" addons/selenyte "$work/new"
new=$work/new/addons/selenyte
echo "$version" >"$new/version.txt"

# compare <folder> <its label> <folder> <its label>
compare() {
  local found status=0
  found=$(diff -rq "$1" "$3") || status=$?
  [ "$status" -le 1 ] || return "$status" # 1 is a difference, and more is a failure.
  [ -n "$found" ] || return 0
  found=${found//"$1"/"<$2>"}
  found=${found//"$3"/"<$4>"}
  printf '  %s\n' "${found//$'\n'/$'\n  '}"
}

if [ -d "$target" ]; then
  current=$(cat "$target/version.txt" 2>/dev/null || echo unknown)
  echo "Selenyte in $game: $current -> $version"
  compare "$target" "the game" "$new" "$version"
  if [ "$current" != unknown ]; then
    extract_version "$current" addons/selenyte "$work/old"
    echo "$current" >"$work/old/addons/selenyte/version.txt"
    edits=$(compare "$work/old/addons/selenyte" "$current" "$target" "the game")
    [ -z "$edits" ] || printf 'Changed inside the game, and lost with the update:\n%s\n' "$edits"
  fi
else
  echo "Selenyte in $game: none -> $version"
fi

if [ "$apply" = no ]; then
  echo "Nothing was changed. Add --apply to do it."
  exit 0
fi
# Git keeps what is committed, so an update can always be undone.
if [ -d "$target" ]; then
  unsaved=$(git -C "$game" status --porcelain --untracked-files=all --ignored -- addons/selenyte) || {
    echo "Git does not keep $game, so the update could not be undone." >&2
    exit 1
  }
  if [ -n "$unsaved" ]; then
    printf 'Commit or undo these first. With !!, git ignores them:\n%s\n' "$unsaved" >&2
    exit 1
  fi
fi
rm -rf -- "$target"
mkdir -p "$game/addons"
cp -r "$new" "$target"
godot --headless --path "$game" --import >"$work/log" 2>&1 || { cat "$work/log"; exit 1; }
echo "Done. Run the tests of the game."
