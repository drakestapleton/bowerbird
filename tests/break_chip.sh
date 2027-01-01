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
n=0
m=0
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
  n=$((n + 1))
  change "$3" "$4" "$5" || return 0
  got=0; TMPDIR="$work" sh "$work/copy/build.sh" --chip > "$logs/$1.log" 2>&1 || got=$?
  echo "exit $got" >> "$logs/$1.log"
  if [ "$got" = 1 ] && grep -q "^FAIL graphics chip: .*$2" "$logs/$1.log"; then echo "caught $1: $(grep '^FAIL' "$logs/$1.log" | cut -c1-150)"; else echo "FAIL $1: exit $got"; bad=1; fi
}
# stops NAME WORDS FILE OLD NEW: the picture has to be the processor's, with these words
stops() {
  m=$((m + 1))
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
broken polished-metal-is-not-noticed "is not the picture" src/chip/on_path.om "    mark_shiny bounce" "    mark_shiny 1"
broken first-part-is-forgotten "is not the picture" src/chip/on_picture.om "        if eq s first_part" "        if eq s 0"
broken pattern-lumps-in-another-shape "is not the picture" src/chip/on_draw.om "  put sk_sizes add p 2 z" "  put sk_sizes add p 2 x"
broken rings-missing "rain is not the picture" src/chip/on_places.om "      drops = 27" "      drops = 9"
broken mist-not-laid "mist is not the picture" src/chip/on_draw.om "  misty = ne get pm_rule 0 0.0f32" "  misty = false"
broken blades-missing "meadow is not the picture" src/chip/on_grass.om "  while lt j 12" "  while lt j 9"
broken room-boards-missing "room is not the picture" src/chip/on_places.om "  last = chip_pick low uint RM_BOXES uint RM_WINDOW_BOXES" "  last = uint RM_WINDOW_BOXES"
broken surface-kept-in-the-wrong-place "is not the picture" src/chip/on_park.om "    put ps add PS_N k parked add PARK_SURFACE uint k" "    put ps add PS_N k parked add PARK_SURFACE add 9 uint k"
broken answer-about-light-lost "is not the picture" src/chip/on_path.om "        add_light get cq_share 0 ulong bounce" "        add_light mul 0.9f32 get cq_share 0 ulong bounce"
broken deep-children-forgotten "heap is not the picture" src/chip/on_ray.om "        put cw_kept add p 32 f" "        put cw_kept add p 32 PT_BIG"
broken seen-through-glass-lost-in-the-air "haze is not the picture" src/chip/on_picture.om "    hold_guide" "    take_guide"
broken lamp-forgets-who-asked "is not the picture" src/chip/on_park.om "    put pl_from k parked add PARK_FROM uint k" "    put pl_from k parked PARK_FROM"
broken room-forgets-what-it-learned "is not the picture" src/chip/on_park.om "    b = uint parked PARK_LEARNED" "    b = uint 0"
broken jump-made-anyway "beams is not the picture" src/chip/chip_code.om "  if and eq guard 7 ne minus 0" "  if and eq guard 8 ne minus 0"
stops chip-stops-in-the-middle "full or did not answer" src/chip/on_launch.om "  if not gbbsubmit 10000000000" "  if or gt get chip_count 3 2 not gbbsubmit 10000000000"
stops too-many-numbers "more than the graphics chip can take" src/chip/on_draw.om "  if eq need 0" "  if gt need 0"
stops work-cut-short "full or did not answer" src/chip/on_picture.om "const ROUNDS_MOST uint 100000" "const ROUNDS_MOST uint 30"
stops chip-stays-crowded "full or did not answer" src/chip/on_launch.om "    if open_once" "    fine = open_once
    put nverr 0 CHIP_CROWDED
    if false"
# lasts NAME FILE OLD NEW: trouble that passes. The picture has to come from the chip, the same one, with no words.
lasts() {
  change "$2" "$3" "$4" || return 0
  TMPDIR="$work" sh "$work/copy/build.sh" --engine > "$logs/$1.log" 2>&1 || { echo "FAIL $1: not built"; bad=1; return 0; }
  g="$repo/examples/Glass.omscene"; got=0
  "$work/copy/build/bowerbird-still" "$repo/assets" "$g" - 240 136 light=real samples=8 > "$work/again" 2> "$work/said" || got=$?
  if [ "$got" = 0 ] && [ ! -s "$work/said" ] && [ "$(wc -c < "$work/again")" = "$(wc -c < "$work/cpu")" ] && ! cmp -s "$work/cpu" "$work/again"; then echo "went on after $1"; else echo "FAIL $1: exit $got, $(cat "$work/said")"; bad=1; fi
}
lasts chip-is-crowded-for-a-moment src/chip/on_launch.om "    if open_once" "    fine = open_once
    if lt try 2
      put nverr 0 CHIP_CROWDED
      fine = false
    end
    if fine"
stops chip-is-full "full or did not answer" src/chip/on_launch.om "  m = nvalloc total true" "  put nverr 0 -12
  m = long 0"
[ $bad = 0 ] && echo "PASS $n broken versions were caught, and $m times the processor finished the picture" || exit 1
