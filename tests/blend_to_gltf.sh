#!/usr/bin/env bash
# Turns a new Blender file into a model with `blend_to_gltf.sh`, in a temporary copy of the
# project, and checks the model there. It needs Blender.
#
#   tests/blend_to_gltf.sh
set -euo pipefail

here=$(realpath "$(dirname "$0")/..")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
base=$work/selenyte
model=$base/tests/samples/model.glb
convert=$base/addons/selenyte/models/blend_to_gltf.sh
failures=0

check() { # <message> <command...>
  local message=$1
  shift
  "$@" || { echo "FAIL: $message"; failures=$((failures + 1)); }
}
refuses() { # <what it says> <command...>
  local says=$1 status=0 output
  shift
  output=$("$@" 2>&1) || status=$?
  [ "$status" -ne 0 ] && [[ $output == *"$says"* ]]
}

mkdir -p "$base"
git -C "$here" ls-files -z --cached --others --exclude-standard \
  | tar -C "$here" --null --files-from=- -c | tar -x -C "$base"
rm "$model" # So that only a new one can pass.

"$base/tests/samples/make_model.sh"
check "the model is there" [ -s "$model" ]
check "the model is right" timeout 60 godot --headless --fixed-fps 60 --path "$base" \
  --script res://tests/run.gd -- --only=test_model_

echo "not a Blender file" >"$work/broken.blend"
check "a broken Blender file is refused" refuses "broken.blend" \
  "$convert" "$work/broken.blend" "$base/broken.glb"
check "and makes no model" [ ! -e "$base/broken.glb" ]
check "a file that does not exist is refused" refuses "none.blend" \
  "$convert" "$work/none.blend" "$base/none.glb"
check "a model outside the project is refused" refuses "must be inside" \
  "$convert" "$work/broken.blend" "$work/outside.glb"
check "a model that is not a .glb is refused" refuses "must be inside" \
  "$convert" "$work/broken.blend" "$base/model.gltf"

if [ "$failures" -gt 0 ]; then
  echo "FAILED: $failures"
  exit 1
fi
echo "The Blender model passed"
