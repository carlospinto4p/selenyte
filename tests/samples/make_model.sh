#!/usr/bin/env bash
# Makes `model.glb` again, from Blender to Godot. Then run `tests/run.gd`, which
# checks the model. Needed after a change in `addons/selenyte/models/`.
set -euo pipefail

here=$(realpath "$(dirname "$0")")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
blender --background --factory-startup --python-exit-code 1 \
  --python "$here/make_model.py" -- "$work/model.blend" >"$work/log" 2>&1 \
  || { cat "$work/log"; exit 1; }
"$here/../../addons/selenyte/models/blend_to_gltf.sh" "$work/model.blend" "$here/model.glb"
