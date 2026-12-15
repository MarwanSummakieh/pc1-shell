#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/pc1-controller-check.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT
cp -a "$repo/shell" "$work/shell"
rm -rf -- "$work/shell/.godot"
rm -f -- "$work/shell/bin/browser-engine.gdextension"
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
export PC1_SHELL_WINDOWED=1
"${GODOT_BIN:-godot}" --headless --path "$work/shell" --import > "$work/import.log" 2>&1
"${GODOT_BIN:-godot}" --headless --path "$work/shell" --script "$repo/tests/controller_shell.gd" \
    --audio-driver Dummy > "$work/check.log" 2>&1 || { cat "$work/check.log"; exit 1; }
cat "$work/check.log"
if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|FAIL:' "$work/import.log" "$work/check.log"; then
    cat "$work/import.log"
    exit 1
fi
grep -q 'Controller routing shell checks: 0 failure(s)' "$work/check.log"
"${GODOT_BIN:-godot}" --headless --path "$work/shell" --script "$repo/tests/controller_home.gd" \
    --audio-driver Dummy > "$work/home.log" 2>&1 || { cat "$work/home.log"; exit 1; }
cat "$work/home.log"
! grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|FAIL:' "$work/home.log"
grep -q 'Controller Home checks: 0 failure(s)' "$work/home.log"
