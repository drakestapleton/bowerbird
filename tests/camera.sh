#!/bin/sh
# SPDX-License-Identifier: MIT
# camera= of bowerbird shot: files and ready-made moves, the same film however many programs draw it, refusals.
# usage: camera.sh PROGRAMS_FOLDER REPOSITORY   (needs ffmpeg for the films, no model)
# BEFORE=folder of older programs also checks that a shot without camera= is byte for byte what it was.
set -eu
here="$2"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-camera.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
mkdir "$work/programs"
cp "$1/bowerbird" "$1/bowerbird-still" "$1/bowerbird-film" "$work/programs/"
ln -s "$here/assets" "$work/assets"
B="$work/programs/bowerbird"; S="$work/programs/bowerbird-still"
P="$here/examples/Shapes.omscene"
cd "$work"
fail() { echo "FAIL camera: $1" >&2; exit 1; }

# Raw pictures from the painter: FIRST EVERY COUNT TURN ZOOM [CAMERA]
raw() { "$S" assets "$P" - 128 72 "$@"; }
printf '# written by hand\n0 turn=-10 tilt=30 distance=8 look=0,0,0\n0.2 turn=20 tilt=10 distance=4\n0.3 cut turn=80 lens=60\n0.5 straight turn=60\n' > move.txt
size=27648
raw 0 1 15 360 100 "$(cat move.txt)" > one.rgb
[ "$(wc -c < one.rgb | tr -d ' ')" = $((15 * size)) ] || fail "15 pictures expected"
for i in 0 1 2; do raw $i 3 15 360 100 "$(cat move.txt)" > "part$i.rgb"; done
for f in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do
  dd if="part$((f % 3)).rgb" bs=$size skip=$((f / 3)) count=1 2>/dev/null
done > three.rgb
cmp one.rgb three.rgb || fail "three programs draw other pictures than one"
# A file that says nothing but a time leaves the camera where the project has it.
raw 0 1 5 360 100 > plain.rgb
raw 0 1 5 360 100 "0" > still.rgb
cmp plain.rgb still.rgb || fail "a camera file without values is not the project's own camera"
"$B" camera "$P" > own.txt || fail "the project's camera was not written down"
grep -q '^0 turn=16 tilt=24 distance=6.15 look=0,-0.18,0 lens=30.46$' own.txt || fail "another camera: $(tail -1 own.txt)"
# A low camera that looks up from under the floor stays above it, and one between the objects still draws.
raw 0 1 1 360 100 "0 tilt=-30 distance=9" > low.rgb
raw 0 1 1 360 100 "0 tilt=2 distance=0.5 look=0,-1,0" > near.rgb
[ "$(wc -c < low.rgb | tr -d ' ')$(wc -c < near.rgb | tr -d ' ')" = "$size$size" ] || fail "a low or a near camera drew nothing"

raw 0 1 1 360 100 "$(cat "$here/examples/rocket-camera.txt")" > example.rgb || fail "the example camera file is refused"

if [ -n "${BEFORE:-}" ]; then
  for args in "360 100" "320 165" "400 50"; do
    for project in Shapes Sunset Neon; do
      # shellcheck disable=SC2086
      "$S" assets "$here/examples/$project.omscene" - 128 72 0 5 15 $args > new.rgb
      # shellcheck disable=SC2086
      "$BEFORE/bowerbird-still" assets "$here/examples/$project.omscene" - 128 72 0 5 15 $args > old.rgb
      cmp new.rgb old.rgb || fail "$project $args changed"
    done
  done
fi

if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  echo "NOT_RUN camera films: ffmpeg is not on this computer. The pictures passed."
  exit 0
fi
count() { ffprobe -v error -count_frames -select_streams v -show_entries stream=nb_read_frames -of csv=p=0 "$1" | tr -d '\n,'; }
refusals=0
# want CODE WORDS COMMAND...   WORDS must be in what the command says
want() {
  code=$1; words=$2; shift 2
  got=0; "$@" >said.txt 2>&1 || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $*"
  [ -z "$words" ] || grep -q -- "$words" said.txt || fail "no '$words' in: $(cat said.txt)"
  if [ "$code" != 0 ]; then refusals=$((refusals + 1)); fi
}
want 0 "" "$B" shot "$P" all.mp4 224x128 camera=move.txt
[ "$(count all.mp4)" = 15 ] || fail "the film is not as long as its camera file"
if command -v taskset >/dev/null 2>&1; then
  cpu="$(taskset -cp $$ | sed 's/.*: //; s/[-,].*//')"
  want 0 "" taskset -c "$cpu" "$B" shot "$P" alone.mp4 224x128 camera=move.txt
  # x264 packs a little differently with fewer processors, camera or not, so compare what is seen, picture by picture.
  worst="$(ffmpeg -nostdin -i all.mp4 -i alone.mp4 -lavfi psnr=stats_file=- -f null - 2>/dev/null | sed -n 's/.*psnr_avg:\([0-9inf]*\).*/\1/p' | sed 's/inf/99/' | sort -n | head -1)"
  [ "${worst:-0}" -ge 40 ] || fail "one processor makes another film, psnr $worst"
fi
want 0 "" "$B" shot "$P" longer.mp4 224x128 seconds=0.7 camera=move.txt
[ "$(count longer.mp4)" = 21 ] || fail "seconds= does not decide the length"
for name in push-in pull-out rise orbit slide reveal; do
  want 0 "" "$B" shot "$P" "$name.mp4" 128x224 seconds=0.5 camera="$name"
  [ "$(count "$name.mp4")" = 15 ] || fail "$name is not half a second long"
  ffmpeg -v error -nostdin -i "$name.mp4" -frames:v 1 -f md5 - >> firsts.txt
done
[ "$(sort -u firsts.txt | wc -l | tr -d ' ')" = 6 ] || fail "two moves begin with the same picture"

# In the realistic look a moving camera blurs, but never across a cut: the picture before it is as sharp as with a camera that stands still.
real() { "$S" assets "$P" - 96 64 14 99 15 360 100 "$1" light=real samples=4 blur=100; }
real '0 turn=0
0.5 cut turn=120' > before-cut.rgb
real '0 turn=0' > no-cut.rgb
real '0 turn=0
0.4 turn=0
0.5 straight turn=20' > no-cut-moving.rgb
[ "$(wc -c < before-cut.rgb | tr -d ' ')" = 18432 ] || fail "no realistic picture with a planned camera"
cmp before-cut.rgb no-cut.rgb || fail "two views mix at a cut in the realistic look"
! cmp -s no-cut-moving.rgb no-cut.rgb || fail "a planned camera does not move in the realistic look"

# The record beside a film knows the camera file, by name only.
want 0 "Yes" "$B" check all.mp4
grep -q 'word camera=move.txt' all.mp4.record || fail "the camera file is not in the record"
grep -q '^input .* move.txt' all.mp4.record || fail "the camera file has no sum in the record"
want 0 "byte for byte" "$B" check all.mp4 again "$(dirname "$P")"
cp move.txt kept.txt
printf '# later\n' >> move.txt
want 46 "move.txt" "$B" check all.mp4 "$(dirname "$P")"
mv kept.txt move.txt
want 0 "byte for byte" "$B" check push-in.mp4 again "$(dirname "$P")"

printf '0 turn=0\n1 turn=NaN\n' > nan.txt
printf '0 turn=0\n2 turn=5\n1 turn=9\n' > order.txt
printf '0 turn=0\n1 spin=9\n' > word.txt
printf '0 turn=0\n\n1 tilt=99\n' > range.txt
: > empty.txt
head -c 30000 /dev/zero | tr '\0' '0' > long.txt
head -c 200 "$S" > binary.txt
mkdir folder
new() { "$B" shot "$P" new.mp4 224x128 "$@"; }
want 44 "line 2: that is not a plain number" new camera=nan.txt
want 44 "line 3: its second must be later" new camera=order.txt
want 44 "line 2: a word I do not know" new camera=word.txt
want 44 "line 3: tilt=" new camera=range.txt
want 44 "line 1: there is no camera" new camera=empty.txt
want 44 "too long" new camera=long.txt
want 44 "too long" new camera=/dev/zero
want 44 "line 1: " new camera=binary.txt
want 44 "ready-made move" new camera=missing.txt
want 44 "ready-made move" new camera=pushin
want 44 "ready-made move" new camera=folder
want 2 "not both" new camera=orbit turn=20
want 2 "not both" new turn=20 camera=move.txt
want 2 "once" new camera=
want 2 "once" new camera=orbit camera=rise
want 2 "check the arguments" "$B" camera
want 40 "could not open" "$B" camera move.txt
want 40 "could not draw" "$B" shot move.txt new.mp4 224x128 camera=orbit
[ "$(grep -c "not a Bowerbird project" said.txt)" = 1 ] || fail "the reason has to be there once: $(cat said.txt)"
want 3 "already there" "$B" shot "$P" all.mp4 224x128 camera=orbit
[ ! -e new.mp4 ] || fail "a refused film left a file"
echo "PASS camera: a file and 6 ready-made moves, the same pictures from 1 and 3 programs, the project's own camera kept, $refusals refusals, no file left behind"
