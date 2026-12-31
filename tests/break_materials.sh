#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Shows that tests/materials.sh can fail. Breaks one thing at a time in a copy, and wants the test for it to say so.
# usage: sh tests/break_materials.sh [LOG_FOLDER]
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-break.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
logs="${1:-$work/logs}"
mkdir -p "$logs"
bad=0; count=0
# broken NAME WORDS FILE OLD NEW: the test must end with 1 and say WORDS
broken() {
  rm -rf "$work/copy"; mkdir "$work/copy"
  cp -R "$repo/src" "$repo/tools" "$repo/tests" "$repo/build.sh" "$work/copy/"
  ln -s "$repo/assets" "$work/copy/assets"; ln -s "$repo/examples" "$work/copy/examples"
  f="$work/copy/$3"
  [ "$(grep -cF -- "$4" "$f")" = 1 ] || { echo "FAIL $1: the line to break is not there once"; bad=1; return; }
  OLD="$4" NEW="$5" awk '{ i = index($0, ENVIRON["OLD"]); if (i) $0 = substr($0, 1, i - 1) ENVIRON["NEW"] substr($0, i + length(ENVIRON["OLD"])); print }' "$f" > "$f.new"
  mv "$f.new" "$f"
  got=0; TMPDIR="$work" sh "$work/copy/build.sh" --materials > "$logs/$1.log" 2>&1 || got=$?
  echo "exit $got" >> "$logs/$1.log"
  if [ "$got" = 1 ] && grep -qF "FAIL materials: $2" "$logs/$1.log"; then echo "caught $1"; count=$((count + 1)); else echo "FAIL $1: exit $got, see $logs/$1.log"; bad=1; fi
}
F=src/gltf/gltf_finish.om
broken half-metal-is-metal "one.glb does not say" $F "if and known ge get look add q 4 GFIN_HALF" "if and known ge get look add q 4 0.3f64"
broken metal-is-forgotten "one.glb does not say" $F "if and known ge get look add q 4 GFIN_HALF" "if and known ge get look add q 4 2.0f64"
broken glass-as-dull-as-metal "one.glb does not say" $F "dull = GFIN_DULL_GLASS" "dull = GFIN_DULL_METAL"
broken shiny-turns-into-metal "Rigged-2.glb says extras" $F "if ne get gfin_row add b 14 0.0f64" "if ne get gfin_row add b 4 0.0f64"
broken lamp-strength-is-not-saved "one.glb does not say" src/gltf/gltf_save.om "out_float get finish_amount i" "out_float 1.0f64"
broken quick-shine-is-not-kept "the materials changed" $F "put gfin_row add b 5 unit_clamp" "v = unit_clamp"
broken too-large-is-taken "expected 54, got 0" $F "gt v add high 0.0001f64" "gt v add high 1000.0f64"
broken no-distance-is-taken "expected 54, got 0" $F "if le v 0.0f64" "if lt v 0.0f64"
broken paint-is-not-seen "colors in the realistic look" src/path_trace.om "  pdye_load get pt_met 0" "  note"
[ $bad = 0 ] && echo "PASS each of the $count broken versions was caught by its own test" || exit 1
