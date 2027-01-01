#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Shows that the tests of the graphics chip can fail, and what happens when the chip stops. Breaks one thing at a time in a copy. Needs an NVIDIA GB10.
# usage: sh tests/break_chip.sh [LOG_FOLDER]
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-break.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
logs="${1:-$work/logs}"
mkdir -p "$logs"
bad=0
count=0
# change FILE OLD NEW: in a new copy
change() {
  rm -rf "$work/copy"; mkdir "$work/copy"
  cp -R "$repo/src" "$repo/tools" "$repo/tests" "$repo/build.sh" "$work/copy/"
  for name in engine assets examples; do ln -s "$repo/$name" "$work/copy/$name"; done
  f="$work/copy/$1"
  [ "$(grep -cF -- "$2" "$f")" = 1 ] || { echo "FAIL $1: the line to break is not there once: $2"; bad=1; return 1; }
  OLD="$2" NEW="$3" awk '{ i = index($0, ENVIRON["OLD"]); if (i) $0 = substr($0, 1, i - 1) ENVIRON["NEW"] substr($0, i + length(ENVIRON["OLD"])); print }' "$f" > "$f.new"
  mv "$f.new" "$f"
}
# broken NAME WORDS FILE OLD NEW: the test has to stop with these words
broken() {
  count=$((count + 1))
  change "$3" "$4" "$5" || return 0
  got=0; TMPDIR="$work" sh "$work/copy/build.sh" --chip > "$logs/$1.log" 2>&1 || got=$?
  echo "exit $got" >> "$logs/$1.log"
  if [ "$got" = 1 ] && grep -q "^FAIL graphics chip: .*$2" "$logs/$1.log"; then echo "caught $1: $(grep '^FAIL' "$logs/$1.log" | cut -c1-150)"; else echo "FAIL $1: exit $got"; bad=1; fi
}
# stops NAME WORDS FILE OLD NEW: the picture has to be the processor's, with these words
stops() {
  change "$3" "$4" "$5" || return 0
  TMPDIR="$work" sh "$work/copy/build.sh" --engine > "$logs/$1.log" 2>&1 || { echo "FAIL $1: not built"; bad=1; return 0; }
  s="$work/copy/build/bowerbird-still"; g="$repo/examples/Glass.omscene"
  "$s" "$repo/assets" "$g" - 240 136 light=real samples=8 on=processor > "$work/cpu"
  got=0; "$s" "$repo/assets" "$g" - 240 136 light=real samples=8 > "$work/chip" 2> "$work/said" || got=$?
  cat "$work/said" >> "$logs/$1.log"; echo "exit $got" >> "$logs/$1.log"
  if [ "$got" = 0 ] && cmp -s "$work/cpu" "$work/chip" && grep -q "$2" "$work/said"; then echo "finished after $1: $(cat "$work/said")"; else echo "FAIL $1: exit $got, $(cat "$work/said")"; bad=1; fi
}
broken child-forgotten "is not the picture" src/chip/on_ray.om "    s = add s chip_pick lt get cn_far sub 3 j PT_BIG uint 1 uint 0" "    s = add s chip_pick lt get cn_far sub 3 j 1.5f32 uint 1 uint 0"
broken chance-in-another-order "is not the picture" src/chip/on_path.om "    b = get pr_pair 1" "    b = get pr_pair 0"
broken filter-too-weak "is not the picture" src/chip/on_clean.om "    b = fma d 6.0f32 b" "    b = fma d 9.0f32 b"
broken nine-pixels-not-compared "is not the picture" src/chip/on_clean.om "  put sh_rest_to add q 3 div m n" "  put sh_rest_to add q 3 0.0f32"
broken halo-forgotten "is not the picture" src/chip/on_draw.om "      put sh_much 1 0.05f32" "      put sh_much 1 0.0f32"
broken things-stand-still "moving is not the picture" src/chip/on_ray.om "  if ne get pt_size 1 0" "  if ne get pt_size 1 get pt_size 1"
broken chance-from-the-launch "many-launches is not the picture" src/chip/on_picture.om "  seed_pixel x y get real_time 0" "  seed_pixel x add y get cp_rows 0 get real_time 0"
broken earlier-light-lost "is not the picture" src/chip/on_picture.om "      put cp_sum k mul t get pq_sum add p k" "      put cp_sum k 0.0f32"
broken glass-looks-once "glass is not the picture" src/chip/on_draw.om "    for k ulong MORE_ROUNDS" "    for k ulong 1"
broken asks-the-wrong-round "glass is not the picture" src/chip/on_draw.om "      put cp_rows 6 add k 1" "      put cp_rows 6 add k 2"
broken pattern-lumps-in-another-shape "is not the picture" src/chip/on_draw.om "  put sk_sizes add p 2 z" "  put sk_sizes add p 2 x"
broken rings-missing "rain is not the picture" src/chip/on_places.om "      drops = 27" "      drops = 9"
broken mist-not-laid "mist is not the picture" src/chip/on_draw.om "  misty = ne get pm_rule 0 0.0f32" "  misty = false"
broken blades-missing "meadow is not the picture" src/chip/on_grass.om "  while lt j 12" "  while lt j 9"
broken room-boards-missing "room is not the picture" src/chip/on_places.om "  last = chip_pick low uint RM_BOXES uint RM_WINDOW_BOXES" "  last = uint RM_WINDOW_BOXES"
broken jump-made-anyway "beams is not the picture" src/chip/chip_code.om "  if and eq guard 7 ne minus 0" "  if and eq guard 8 ne minus 0"
stops chip-stops-in-the-middle "full or did not answer" src/chip/on_launch.om "  if not gbbsubmit 10000000000" "  if or gt get chip_count 3 2 not gbbsubmit 10000000000"
stops scene-too-deep "more than the graphics chip can take" src/chip/on_draw.om "gt need 128" "gt need 4"
stops chip-is-full "full or did not answer" src/chip/on_launch.om "  m = nvalloc total true" "  put nverr 0 -12
  m = long 0"
[ $bad = 0 ] && echo "PASS $count broken versions were caught, and 3 times the processor finished the picture" || exit 1
