#!/usr/bin/env bash
# Runs a PlayTest in a real window that nobody sees, with real graphics.
#
#   addons/selenyte/testing/run_in_window.sh res://tests/window.gd [pictures folder] [--only=<text>] [--no-skips]
#
# With --only, it runs the tests with that text in their name. With --no-skips, a test
# that leaves something out fails.
# It needs Linux and `cage`, and exits with the test's own exit code. Without a
# folder, the pictures go to a temporary one.
set -euo pipefail

usage="usage: run_in_window.sh <res://test.gd> [pictures folder] [--only=<text>] [--no-skips]"
options=()
places=()
for argument in "$@"; do
  case $argument in
    --only=* | --no-skips) options+=("$argument") ;;
    --*) echo "$usage" >&2; exit 2 ;;
    *) places+=("$argument") ;;
  esac
done
test=${places[0]:?$usage}
project=$(realpath "$(dirname "$0")/../../..")
pictures=$(realpath -m "${places[1]:-$(mktemp -d)}")
command -v cage >/dev/null || { echo "Install cage first." >&2; exit 2; }
mkdir -p "$pictures"

# A runtime folder of its own and no session bus, so that nothing here touches
# the desktop or starts a helper that outlives the run.
runtime=$(mktemp -d)
trap 'rm -rf -- "$runtime"' EXIT

status=0
# The game uses X11 because on Wayland it waits for the screen, and every frame
# then takes 16 ms. A core limit of 1 byte keeps a crash out of the system's
# crash reports.
XDG_RUNTIME_DIR=$runtime DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent \
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
  timeout "${TEST_TIMEOUT:-60}" prlimit --core=1:1 -- cage -d -- \
  godot --path "$project" --display-driver x11 --audio-driver Dummy \
  --disable-vsync --fixed-fps 60 --script "$test" -- "--pictures=$pictures" "${options[@]}" \
  >"$runtime/log" 2>&1 || status=$?

if [ "$status" -eq 0 ]; then
  # A test that stopped before its end can also exit with 0.
  grep -qx 'All tests passed' "$runtime/log" || { cat "$runtime/log"; exit 1; }
  grep -E '^(Picture|Speed of|SKIPPED|Skipped|All tests)' "$runtime/log"
else
  cat "$runtime/log"
  [ "$status" -ne 124 ] || echo "Stopped: it took longer than ${TEST_TIMEOUT:-60} seconds."
fi
exit "$status"
