#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Shows that the tests of music, small sounds, volume= and duck can fail. Breaks one thing at a time in a copy, and wants the test to say what.
# usage: sh tests/break_music.sh [LOG_FOLDER]     (needs ffmpeg, about eight minutes)
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-break.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
logs="${1:-$work/logs}"
mkdir -p "$logs"
bad=0; count=0
# broken NAME WORDS FILE OLD NEW: WORDS must be in what the test says
broken() {
  count=$((count + 1))
  rm -rf "$work/copy"; mkdir "$work/copy"
  cp -R "$repo/src" "$repo/tools" "$repo/tests" "$repo/engine" "$repo/build.sh" "$work/copy/"
  ln -s "$repo/assets" "$work/copy/assets"
  f="$work/copy/$3"
  [ "$(grep -cF -- "$4" "$f")" = 1 ] || { echo "FAIL $1: the line to break is not there once"; bad=1; return; }
  OLD="$4" NEW="$5" awk '{ i = index($0, ENVIRON["OLD"]); if (i) $0 = substr($0, 1, i - 1) ENVIRON["NEW"] substr($0, i + length(ENVIRON["OLD"])); print }' "$f" > "$f.new"
  mv "$f.new" "$f"
  got=0; TMPDIR="$work" sh "$work/copy/build.sh" --music > "$logs/$1.log" 2>&1 || got=$?
  echo "exit $got" >> "$logs/$1.log"
  if [ "$got" = 1 ] && grep -q "$2" "$logs/$1.log"; then echo "caught $1"; else echo "FAIL $1: exit $got, $(tail -2 "$logs/$1.log" | head -1)"; bad=1; fi
}
broken out-of-tune "written notes are missing" src/music/music_math.om "ret mul 440.0f64 two_up div sub k 69.0f64 12.0f64" "ret mul 452.0f64 two_up div sub k 69.0f64 12.0f64"
broken tune-ignores-chords "does not fit its chords" src/music/music_tune.om "    key = chord_near key bits gt key last" "    key = add 1 chord_near key bits gt key last"
broken too-loud "loudness is wrong" tools/music.om "finish_sound -16.0f64" "finish_sound -13.0f64"
broken no-soft-end "begin and end in silence" src/music/music_master.om "    put mix_l j f32 mul g f64 get mix_l j" "    put mix_l j get mix_l j"
broken no-limit-for-peaks "too loud or silent" src/music/music_master.om "      g = fmin 1.0f64 div sum f64 AHEAD" "      g = 1.0f64"
broken moments-late "the moments are not where" src/music/music_plan.om "add get mark_t i div mul d f64 k f64 b" "add add 0.05f64 get mark_t i div mul d f64 k f64 b"
broken seed-ignored "another seed changes nothing" src/music/music_words.om "    put ask_n 1 ulong v" "    put ask_n 1 1"
broken volume-ignored "is not half" tools/sound_mix.om "  if ne loud 0" "  if eq loud 999"
broken duck-too-little "not low enough" tools/sound_mix.om "aeval=1-0.7*val(0)|1-0.7*val(1)" "aeval=1-0.3*val(0)|1-0.3*val(1)"
broken duck-jumps "a jump of" tools/sound_mix.om "lowpass=f=1.0:" "lowpass=f=40:"
broken duck-before-the-voice "not steady" tools/sound_mix.om ",aeval=val(0)+0.00001|val(1)+0.00001" ""
broken recordings-too-early "a recording at 6 seconds" tools/sound_mix.om "    ret 450" "    ret 0"
broken clips-end-too-early "duck in clip: not steady at 10" tools/sound_mix.om "[first]adelay=450:all=1[parts]" "[first]anull[parts]"
[ $bad = 0 ] && echo "PASS each of the $count broken versions was caught by its own test" || exit 1
