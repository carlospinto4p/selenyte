#!/usr/bin/env bash
# Runs every suite that needs no window, a few at a time, and fails if one does.
#
#   tests/all.sh [suite.gd ...]
#
# A suite is a script in tests/ with a `test_` method, so a new one is found by itself.
# TEST_JOBS is how many run at once, and TEST_TIMEOUT the seconds that each may take.
set -euo pipefail

cd "$(dirname "$0")/.."
suites=("$@")
if [ $# -eq 0 ]; then
  # `window.gd` is for `run_in_window.sh`.
  mapfile -t suites < <(grep -l '^func test_' tests/*.gd | grep -vx tests/window.gd)
fi
logs=$(mktemp -d)
trap 'rm -rf -- "$logs"' EXIT
export logs

run_suite() { # <suite>
  local status=0 log
  log=$(mktemp -p "$logs")
  # A core limit of 1 byte keeps a crash out of the system's crash reports.
  timeout "${TEST_TIMEOUT:-60}" prlimit --core=1:1 -- \
    godot --headless --fixed-fps 60 --path . --script "res://$1" >"$log" 2>&1 || status=$?
  if [ "$status" -eq 0 ] && grep -qx 'All tests passed' "$log"; then
    echo "passed  $1"
    return
  fi
  [ "$status" -ne 124 ] || echo "Stopped: it took longer than ${TEST_TIMEOUT:-60} seconds." >>"$log"
  # In one go, so that two suites do not mix their lines.
  printf 'FAILED  %s (exit code %d)\n%s\n' "$1" "$status" "$(<"$log")"
  return 1
}
export -f run_suite

# shellcheck disable=SC2016 # The inner shell reads $1.
if printf '%s\0' "${suites[@]}" \
  | xargs -0 -n 1 -P "${TEST_JOBS:-4}" bash -c 'run_suite "$1"' _; then
  echo "All ${#suites[@]} suites passed"
else
  echo "Some suites failed"
  exit 1
fi
