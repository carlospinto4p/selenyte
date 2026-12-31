#!/usr/bin/env bash
# Turns a Blender file into a model that Godot can use, and imports it.
#
#   addons/selenyte/models/blend_to_gltf.sh <model.blend> <folder/model.glb>
#
# The .glb goes inside the project. Keep the .blend outside it, or in a folder
# with an empty file named .gdignore: Godot tries to import any other .blend.
set -euo pipefail

usage="usage: blend_to_gltf.sh <model.blend> <folder/model.glb>"
source=$(realpath -e "${1:?$usage}")
output=$(realpath -m "${2:?$usage}")
here=$(realpath "$(dirname "$0")")
project=$(realpath "$here/../../..")
[[ $output == "$project"/*.glb ]] || { echo "The .glb must be inside $project" >&2; exit 2; }
command -v blender >/dev/null || { echo "Install Blender first." >&2; exit 2; }
mkdir -p "$(dirname "$output")"

log=$(mktemp)
trap 'rm -f -- "$log"' EXIT
# The factory settings, so that the result is the same on every computer, and no
# scripts that are inside the .blend.
blender --background --factory-startup --disable-autoexec "$source" --python-exit-code 1 \
  --python "$here/export_gltf.py" -- "$output" >"$log" 2>&1 || { cat "$log"; exit 1; }
godot --headless --path "$project" --import >"$log" 2>&1 || { cat "$log"; exit 1; }
[ -f "$output.import" ] || { cat "$log"; echo "Godot did not import $output" >&2; exit 1; }
echo "Model: $output"
