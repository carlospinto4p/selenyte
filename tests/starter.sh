#!/usr/bin/env bash
# Makes a game from the files as they are now, committed or not, runs its tests
# and updates it. Everything happens in a temporary folder.
#
#   tests/starter.sh [pictures folder]
set -euo pipefail

here=$(realpath "$(dirname "$0")/..")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
base=$work/selenyte
game=$work/games/sample
failures=0

check() { # <message> <command...>
  local message=$1
  shift
  "$@" || { echo "FAIL: $message"; failures=$((failures + 1)); }
}
fails() { ! "$@" >/dev/null 2>&1; }
refuses() { # <what it says> <command...>
  local says=$1 status=0 output
  shift
  output=$("$@" 2>&1) || status=$?
  [ "$status" -eq 2 ] && [[ $output == *"$says"* ]]
}
save() { # <folder> <message>
  git -C "$1" add -A
  git -C "$1" -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false \
    -c core.hooksPath=/dev/null commit --quiet -m "$2"
}

# A copy of this repository, where a later version can be made.
mkdir -p "$base"
git -C "$here" ls-files -z --cached --others --exclude-standard \
  | tar -C "$here" --null --files-from=- -c | tar -x -C "$base"
git -C "$base" init --quiet --initial-branch=main
save "$base" one
first=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$base/project.godot")

"$base/scripts/new_game.sh" "$game" "Sample & Game"
check "the name is filled in" grep -q 'config/name="Sample & Game"' "$game/project.godot"
check "no name is left to fill in" fails grep -rq --exclude-dir=.godot GAME_NAME "$game"
check "the changelog starts with its version" grep -qE \
  '^### v0\.1\.0 - [0-9]+(st|nd|rd|th) [A-Z][a-z]+ [0-9]{4}$' "$game/changelog.md"
check "the changelog says where it comes from" grep -qxF -- "- Started from Selenyte $first." \
  "$game/changelog.md"
for file in backlog.md roadmap.md .claude/rules/committing.md .claude/settings.json; do
  check "it has $file" [ -s "$game/$file" ]
done
check "each commit is checked" [ -x "$game/.git/hooks/pre-commit" ]
git -C "$game" add -A
check "and the first one passes" env -C "$game" uvx pre-commit@4.6.2 run --all-files
check "the version is recorded" grep -qx "$first" "$game/addons/selenyte/version.txt"
check "the licence goes with it" cmp "$here/LICENSE" "$game/addons/selenyte/LICENSE"
check "a folder that exists is refused" refuses "already exists" \
  "$base/scripts/new_game.sh" "$game" Other
for name in 'A "B"' 'A\B'; do
  check "the name $name is refused" refuses "The name cannot have" \
    "$base/scripts/new_game.sh" "$work/games/refused" "$name"
  check "and nothing is made" [ ! -e "$work/games/refused" ]
done
check "the game passes its tests" timeout 60 godot --headless --fixed-fps 60 --path "$game" \
  --script res://tests/run.gd
check "the game runs in a window" "$game/addons/selenyte/testing/run_in_window.sh" \
  res://tests/window.gd "${1:-$work/pictures}"
check "a test that stops early in a window fails" fails \
  "$here/addons/selenyte/testing/run_in_window.sh" res://tests/samples/stops_early.gd "$work/pictures"
save "$game" one

text=$(<"$base/project.godot")
printf '%s\n' "${text/"$first"/99.0.0}" >"$base/project.godot"
echo "# new" >>"$base/addons/selenyte/default_input.gd"
save "$base" two
echo "# mine" >>"$game/addons/selenyte/follow_camera.gd"

update=$base/scripts/update_game.sh
mkdir "$work/plain"
check "a folder without a game is not updated" refuses "is not a Godot project" \
  "$update" "$work/plain" --apply
check "and stays empty" rmdir "$work/plain"
check "Selenyte itself is not updated" refuses "That is Selenyte itself" "$update" "$base" --apply
check "and does not change" [ -z "$(git -C "$base" status --porcelain)" ]
"$update" "$game" >"$work/preview"
cat "$work/preview"
check "the preview names what the game changed" \
  grep -q 'follow_camera\.gd' <(sed -n '/^Changed inside/,$p' "$work/preview")
check "the preview changes nothing" grep -qx "$first" "$game/addons/selenyte/version.txt"
check "uncommitted changes stop the update" fails "$update" "$game" --apply
check "and are still there" grep -q "# mine" "$game/addons/selenyte/follow_camera.gd"
git -C "$game" checkout --quiet -- addons/selenyte/follow_camera.gd
git -C "$game" config status.showUntrackedFiles no
echo "mine" >"$game/addons/selenyte/mine.txt"
check "a new file stops it, also when git does not show it" fails "$update" "$game" --apply
check "and is still there" grep -q mine "$game/addons/selenyte/mine.txt"
echo "mine.txt" >"$game/.git/info/exclude"
check "an ignored file stops it" fails "$update" "$game" --apply
check "and is still there too" grep -q mine "$game/addons/selenyte/mine.txt"
rm -f "$game/addons/selenyte/mine.txt"
echo "# mine" >>"$game/addons/selenyte/follow_camera.gd"

# The path has what `sed` or a pattern would read as something else.
odd="$work/games/odd #1 [a] & b"
mkdir -p "$odd"
cp -r "$game/project.godot" "$game/addons" "$odd"
"$update" "$odd" | tr -d "'" >"$work/preview_odd" || true # diff quotes such a path.
check "an odd path has the same preview" diff \
  <(grep -v '^Selenyte in' "$work/preview") <(grep -v '^Selenyte in' "$work/preview_odd")
check "a game outside git is not updated" fails "$update" "$odd" --apply
check "and keeps its changes" grep -q "# mine" "$odd/addons/selenyte/follow_camera.gd"
save "$game" two
"$update" "$game" --apply >/dev/null
check "the update brings the new file" grep -q "# new" "$game/addons/selenyte/default_input.gd"
check "the update records the version" grep -qx 99.0.0 "$game/addons/selenyte/version.txt"
save "$game" three
"$update" "$game" "v$first" --apply >/dev/null
check "an older version can be put back" fails grep -q "# new" "$game/addons/selenyte/default_input.gd"
check "a version that does not exist is refused" fails "$update" "$game" 1.2.3 --apply

if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "The starter passed"
