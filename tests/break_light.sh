#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Shows that the tests of the realistic look can fail. Breaks one thing at a time in a copy, and wants the test for it to say so.
# usage: sh tests/break_light.sh [LOG_FOLDER]
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-break.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
logs="${1:-$work/logs}"
mkdir -p "$logs"
bad=0
count=0
# broken NAME CODE FILE OLD NEW: CODE is what the test must end with
broken() {
  count=$((count + 1))
  rm -rf "$work/copy"; mkdir "$work/copy"
  cp -R "$repo/src" "$repo/tools" "$repo/tests" "$repo/build.sh" "$work/copy/"
  ln -s "$repo/engine" "$work/copy/engine"; ln -s "$repo/assets" "$work/copy/assets"; ln -s "$repo/examples" "$work/copy/examples"
  f="$work/copy/$3"
  [ "$(grep -cF -- "$4" "$f")" = 1 ] || { echo "FAIL $1: the line to break is not there once"; bad=1; return; }
  OLD="$4" NEW="$5" awk '{ i = index($0, ENVIRON["OLD"]); if (i) $0 = substr($0, 1, i - 1) ENVIRON["NEW"] substr($0, i + length(ENVIRON["OLD"])); print }' "$f" > "$f.new"
  mv "$f.new" "$f"
  got=0; TMPDIR="$work" sh "$work/copy/build.sh" --light > "$logs/$1.log" 2>&1 || got=$?
  echo "exit $got" >> "$logs/$1.log"
  if [ "$got" = "$2" ]; then echo "caught $1, exit $got"; else echo "FAIL $1: wanted $2, got $got"; bad=1; fi
}
broken metal-loses-light 14 src/path_surface.om "put pf 10 lost" "put pf 10 0.0f32"
broken lamp-too-strong 21 src/path_trace.om "  ret div mul mul 2.0f32 share s" "  ret div mul mul 1.8f32 share s"
broken floor-stays 1 src/path_frame.om "    put pc_rule 2 1.0f32" "    put pc_rule 2 0.0f32"
broken floor-takes-the-ground-too 1 src/path_frame.om "ne get real_look 9 0 eq get pc_rule 5 5.5f32" "ne get real_look 9 0 true"
broken glow-has-one-colour 96 src/path_trace.om "    put pk_rgb k mul x get pk_rgb k" "    put pk_rgb k get pk_rgb k"
broken asked-lamps-have-one-colour 97 src/path_trace.om "  glow_of ulong get pt_owner t t b c" "  glow_of ulong get pt_owner t t c b"
broken sparks-are-dimmed 28 src/studio_finish.om "const GLOW_MOST f64 1000000.0" "const GLOW_MOST f64 100.0"
broken dark-ball-gives-light 23 src/path_trace.om "if gt get pt_made add mul i PM PM_GLOW 0.0f32" "if gt get pt_made add mul i PM PM_GLOW 0.001f32"
broken no-shadow-from-the-sky 27 src/path_trace.om "    chance = mul sky get pk_pick 6" "    put pt_ray 7 0.01f32
    chance = mul sky get pk_pick 6"
broken glass-does-not-bend 32 src/path_trace.om "    s = div -1.0f32 n" "    s = -1.0f32"
broken glass-gives-back-too-much 34 src/path_surface.om "  ret mul 0.5f32 fma a a mul b b" "  ret mul 0.5f32 fma a a mul a a"
broken only-16-different-samples 41 src/path_trace.om "  u = mul u mul get pc_view 24 get pc_view 25" "  put pr_state 1 and get pr_state 1 uint 4026531840
  u = mul u mul get pc_view 24 get pc_view 25"
broken light-below-nothing 51 src/path_trace.om "leave_scene bounce last sub 1.0f32 solid" "leave_scene bounce last sub 0.0f32 solid"
broken chance-from-the-order-of-work 1 src/path_math.om "mix_bits add uint picture uint 2654435769" "mix_bits add uint picture get pr_state 0"
broken own-ground-forgotten 1 src/path_ground.om "put own_ground 0 1" "put own_ground 0 0"
broken painted-light-stays 1 src/path_ground.om "text own_pool_name \"light\"" "text own_pool_name \"lighd\""
broken lamps-give-nothing 1 src/scene_things.om "sc_made FINISH_GLOW mul times much" "sc_made FINISH_NONE 0.0f64"
broken mirrored-samples-are-edges 104 src/path_trace.om "put pc_before 7 1.0f32" "put pc_before 7 0.0f32"
broken evening-without-gold 1 src/path_ground.om "put far_land 2 1" "put far_land 2 0"
broken blades-are-skipped 61 src/path_grass.om "gt low high" "gt add low 0.05f32 high"
broken blades-let-light-pass 66 src/path_grass.om "  put pg_hit 0 get pt_ray 7" "  put pg_hit 0 0.0f32"
broken wind-stands-still 67 src/path_grass.om "    t = get pg_rule 9" "    t = 0.0f32"
broken meadow-is-forgotten 1 src/scene_air.om "    put sc_air NAT_GRASS v" "    put sc_air NAT_GRASS 0.0f64"
broken rings-are-faint 59 src/path_water.om "  s = mul mul 1.1f32 left" "  s = mul mul 0.6f32 left"
broken rings-end-at-once 68 src/path_water.om "  left = sub 1.0f32 div age life" "  left = 1.0f32"
broken rings-are-cut-off 68 src/path_water.om "  for q ulong 9" "  for q ulong 6"
broken no-wake 1 src/path_water.om "  put pw_rings 0 add n 1" "  put pw_rings 0 0"
broken pattern-is-stretched 72 src/path_skin.om "      put sk_six add mul add s 3 3 k mul 0.5f32 add a b" "      put sk_six add mul add s 3 3 k fma 0.3f32 a mul 0.7f32 b"
broken pattern-swims 71 src/path_skin.om "  ret fma v get sk_cut add p 1 get sk_cut add add p 2 from" "  ret fma v get sk_cut add p 1 f32 get tx mul 5 i"
broken surface-is-forgotten 1 src/scene_air.om "  put sc_skin i k" "  put sc_skin i 0"
broken mist-makes-light 75 src/path_mist.om "fma sub 1.0f32 t fmin 2.0f32" "fma sub 1.1f32 t fmin 2.0f32"
broken mist-depth-is-wrong 76 src/path_mist.om "  k = mul mul 0.693147181f32 PM_FAR_HEIGHT get pm_ray 4" "  k = mul PM_FAR_HEIGHT get pm_ray 4"
broken glow-is-too-strong 77 src/path_mist.om "  s = div 0.0698303f32 mul q fsqrt q" "  s = div 0.0795775f32 mul q fsqrt q"
broken helpers-lose-the-mist 1 src/path_frame.om "    put pm_sum add p k bitcast f32" "    v = bitcast f32"
broken sun-counts-twice 78 src/path_inside.om "  sun_asked known bounce" "  sun_asked false bounce"
broken frame-stays-dark 78 src/path_inside.om "  if and gt get pt_ray 2 RM_BACK le window_chance 0.0f32" "  if le window_chance 0.0f32"
broken spots-are-too-bright 78 src/path_inside.om "mul 0.318309886f32 div c s" "mul 0.35f32 div c s"
broken weighed-spots-count-full 78 src/path_inside.om "  flux = mul flux div total mul f32 RM_TRIES worth" "  flux = mul flux 1.0f32"
broken lucky-pixels-keep-their-light 93 src/path_clean.om "const SHARED_NOISE f32 2.0" "const SHARED_NOISE f32 1.0"
broken shadow-edges-are-washed-out 94 src/path_clean.om "const NINE_DIFFER f32 4.0" "const NINE_DIFFER f32 1.0e9"
broken room-is-forgotten 1 src/path_room.om "  if eq nature_is NAT_ROOM 0" "  if ne nature_is NAT_ROOM 99"
broken evening-has-streaks 79 src/path_sky.om "    if ne get pk_look 0 0" "    if eq get pk_look 0 5"
broken day-sky-has-steps 1 src/path_trace.om "  if in_the_vault i" "  if and in_the_vault i eq i 100000"
broken sharp-lines-are-smeared 99 src/path_more.om "  ret fmin spread fmax here mul AROUND_COUNTS around" "  ret spread"
broken lonely-pixels-do-not-ask 100 src/path_more.om "  ret gt s 9.0f32" "  ret gt s 90.0f32"
broken glass-sparkles 1 src/path_more.om "const MORE_ROUNDS ulong 4" "const MORE_ROUNDS ulong 0"
broken lamp-share-is-wrong 21 src/path_lamps.om "      share = mul share div b both" "      share = mul share div a both"
broken small-lamp-is-lost 84 src/path_lamps.om "      if many_owners from to_end" "      if and many_owners from to_end eq from to_end"
broken learned-way-is-turned 86 src/path_learn.om "add f32 and lo 15 v 0.5f32" "add f32 and lo 15 v 0.0f32"
broken weak-paths-are-lost 87 src/path_trace.om "  weaken div 1.0f32 keep" "  weaken 1.0f32"
broken thin-shapes-are-black 89 src/path_trace.om "    way = -1.0f32" "    way = 1.0f32"
broken dots-stay-in-the-corner 90 src/path_clean.om "  ret div 1.0f32 fmin 1.0f32 l" "  ret 1.0f32"
broken specks-stay 92 src/path_clean.om "  mend_edges" "  mend_row 0"
broken real-spots-go-too 91 src/path_mend.om "const OWN_DOUBT f32 4.0" "const OWN_DOUBT f32 4000.0"
broken half-a-side-is-called-finished 101 src/path_round.om "  if and lt a 3 lt b 3" "  if lt a 3"
broken side-is-called-finished-too-soon 101 src/path_round.om "    put er_done j get er_after j" "    put er_done j 7"
broken box-of-the-last-triangle 21 src/path_tree.om "    lo = vmin lo a" "    lo = a"
[ $bad = 0 ] && echo "PASS each of the $count broken versions was caught by its own test" || exit 1
