#!/usr/bin/env bash
# Finds the versions of Selenyte in its git history. The other scripts load it,
# with `here` set to the folder of this repository.

newest_version() {
  git -C "$here" show HEAD:project.godot | sed -n 's/^config\/version="\(.*\)"$/\1/p'
}

# extract_version <version> <folder> <where to>
extract_version() {
  local commit
  # The oldest commit that touched this version number is the one that made it.
  commit=$(git -C "$here" log --format=%H -S"config/version=\"$1\"" -- project.godot | tail -1)
  [ -n "$commit" ] || { echo "Selenyte has no version $1." >&2; return 1; }
  mkdir -p "$3"
  git -C "$here" archive "$commit" "$2" | tar -x -C "$3"
}
