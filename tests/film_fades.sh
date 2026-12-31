#!/bin/sh
# SPDX-License-Identifier: MIT
# Transitions of the film command, read back from the finished films: every picture is counted, and flat colours and tones show what was mixed.
# usage: film_fades.sh PROGRAMS_FOLDER   (needs ffmpeg and ffprobe, no model)
set -eu

if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  echo "NOT_RUN film transitions: ffmpeg is not on this computer"
  exit 0
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-fades.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
B="$(cd "$1" && pwd)/bowerbird"
cd "$work"
fail() { echo "FAIL film transitions: $1" >&2; exit 1; }
make() { rm -f f.mp4 f.mp4.record; "$B" film f.mp4 "$@" 2>errors.txt || fail "could not make $*: $(cat errors.txt)"; }
# Brightness of every picture at column $1 (default the middle), one number a line. Black is 16, white is 235.
light() { ffmpeg -v error -nostdin -i f.mp4 -vf "crop=2:2:${1:-160}:90" -f rawvideo -pix_fmt yuv420p - | od -An -v -tu1 -w6 | awk '{ print $1 }' > light.txt; }
# is PICTURE LEAST MOST
is() { awk -v n="$1" -v a="$2" -v b="$3" 'NR == n + 1 { seen = 1; if ($1 < a || $1 > b) { print "picture " n " is " $1 ", not " a " to " b; exit 1 } } END { if (!seen) exit 1 }' light.txt || fail "$made"; }
long() {
  got=$(wc -l < light.txt | tr -d ' '); [ "$got" = "$1" ] || fail "$made has $got pictures, not $1"
  want=$(awk -v n="$1" 'BEGIN { printf "%.3f", n / 30 }')
  for stream in v a; do
    got=$(ffprobe -v error -select_streams $stream -show_entries stream=duration -of csv=p=0 f.mp4 | tr -d '\n,' | awk '{ printf "%.3f", $1 }')
    [ "$got" = "$want" ] || fail "$made: stream $stream lasts $got seconds, not $want"
  done
}
film() { made="$*"; make "$@"; light; }
# tone FROM UNTIL: the quietest and the loudest hundredth of a second, and the sharpest bend between samples, of the left channel
tone() {
  ffmpeg -v error -nostdin -i f.mp4 -map 0:a -f s16le -ac 1 -ar 48000 - | od -An -v -td2 -w2 | awk -v from="$1" -v until="$2" '
    NR > from * 48000 && NR <= until * 48000 {
      sum += $1 * $1; if (++n == 480) { v = sqrt(sum / 480); if (low == "" || v < low) low = v; if (v > high) high = v; sum = 0; n = 0 }
      bend = a - 2 * b + $1; if (bend < 0) bend = -bend; if (seen > 1 && bend > most) most = bend; a = b; b = $1; seen++ }
    END { printf "%d %d %d\n", low, high, most }'
}

for part in "dark 0x404040 2 440" "pale 0xC0C0C0 2 880" "short 0xC0C0C0 0.5 880"; do
  set -- $part
  ffmpeg -v error -nostdin -f lavfi -i "color=$2:s=320x180:r=30:d=$3" -f lavfi -i "aevalsrc='0.4*sin(2*PI*$4*t)':s=48000:d=$3" \
    -c:v libx264 -qp 4 -pix_fmt yuv420p -c:a aac -b:a 192k "$1.mp4"
done
ffmpeg -v error -nostdin -f lavfi -i color=0x404040:s=320x180 -frames:v 1 dark.png
ffmpeg -v error -nostdin -f lavfi -i color=0xC0C0C0:s=320x180 -frames:v 1 pale.png
ffmpeg -v error -nostdin -f lavfi -i "aevalsrc='0.4*sin(2*PI*660*t)':s=48000:d=0.5" voice.wav

# A cross-fade shows both parts at once, so the film is shorter by its seconds. Half way it is the average of the two.
film same dark.mp4 fade=0.4 pale.mp4
long 108
is 0 70 72; is 48 70 72; is 54 125 127; is 60 180 182; is 107 180 182
awk 'NR > 1 && $1 < last - 1 { exit 1 } { last = $1 }' light.txt || fail "the cross-fade goes back"
set -- $(tone 1.5 2.2)
[ "$1" -gt 4000 ] || fail "the sound drops to $1 inside a cross-fade"
[ "$2" -lt 9500 ] || fail "the sound rises to $2 inside a cross-fade"
[ "$3" -lt 250 ] || fail "a click of $3 inside a cross-fade"

# Through black or white: half of the time before the cut and half after it. The length stays.
film same dark.mp4 black=0.6 pale.mp4
long 120
is 51 70 72; is 60 16 16; is 69 180 182
set -- $(tone 1.6 2.4)
[ "$1" -lt 400 ] || fail "the sound does not go down with the picture"
[ "$3" -lt 250 ] || fail "a click of $3 on the way through black"
film same dark.mp4 white=0.6 pale.mp4
long 120
is 51 70 72; is 60 235 235; is 69 180 182

# At the ends: the first and the last picture are quite black or white, and the sound begins and ends silent.
film same fade=0.5 dark.mp4 white=1
long 60
is 0 16 16; is 15 70 72; is 30 70 72; is 59 235 235
set -- $(tone 0 0.02); [ "$2" -lt 400 ] || fail "the film begins with $2 of sound"
set -- $(tone 1.98 2); [ "$2" -lt 400 ] || fail "the film ends with $2 of sound"

# Wipe and slide: the new picture comes in from the right.
for word in wipe slide; do
  film 320x180 dark.png@1 "$word=0.4" pale.png@1
  long 48
  is 17 69 73
  light 40; is 24 69 73; light 280; is 24 178 183
  is 30 178 183
done

# As long as the parts: allowed. Several in a row, plain cuts between, and other speeds than 30 pictures a second.
film same dark.mp4 fade=2 pale.mp4; long 60; is 30 125 127
film same dark.mp4@0-1 fade=0.5 pale.png@1 dark.png@1in black=0.5 pale.mp4@0.5-1.5; long 105
for rate in 24 25 30000/1001 60; do
  ffmpeg -v error -nostdin -y -f lavfi -i "testsrc2=s=320x180:r=$rate:d=2" -f lavfi -i "sine=d=1.7" -c:v libx264 -pix_fmt yuv420p -c:a aac rate.mp4
  film same rate.mp4 fade=0.4 dark.png@1; long 78
done

# A recording stays at its own time in the finished film.
film 320x180 dark.png@1 fade=0.5 pale.png@1 black=0.4 dark.png@1 sound=voice.wav@1.2
long 75
set -- $(tone 0 1.17); [ "$2" -lt 20 ] || fail "a voice placed at 1.2 is heard before it"
set -- $(tone 1.22 1.68); [ "$1" -gt 7000 ] || fail "a voice placed at 1.2 is not heard there"
set -- $(tone 1.74 2.5); [ "$2" -lt 20 ] || fail "a voice of half a second is too long"

# The largest film there may be: 40 parts, a transition at every place and 32 recordings.
set -- black=0.2
i=0; while [ $i -lt 39 ]; do set -- "$@" dark.png@0.5 fade=0.2; i=$((i + 1)); done
set -- "$@" pale.png@0.5 black=0.2
i=0; while [ $i -lt 32 ]; do set -- "$@" "sound=voice.wav@$((i % 17)).5" volume=30; i=$((i + 1)); done
film 160x128 "$@"; long 366

bad=0
no() {
  bad=$((bad + 1)); got=0
  "$B" film new.mp4 same "$@" >/dev/null 2>&1 || got=$?
  [ "$got" = 2 ] || fail "expected a refusal, got $got: $*"
}
no dark.mp4 fade=0.6 short.mp4
no short.mp4 fade=0.6 dark.mp4
no dark.mp4 fade=2.1 pale.mp4
no dark.mp4 fade=0.3 short.mp4 fade=0.3 dark.mp4
no black=1.5 dark.mp4 black=1.2 pale.mp4
no fade=1.5 dark.mp4 fade=0.6
no dark.mp4 fade=0.5 black=0.5 pale.mp4
no dark.mp4 pale.mp4 black=0.5 fade=0.5
no wipe=0.5 dark.mp4
no dark.mp4 slide=0.5
no fade=0.5
for word in fade= fade=0 fade=0.0 fade=x fade=-1 fade=.5 fade=1. fade=0.55 fade=0.5s fade=1e1 black=60.1 white=99999999999999999999 wipe=1,5 slide=0x1; do
  no dark.mp4 "$word" pale.mp4
done
[ ! -e new.mp4 ] && [ ! -e new.mp4.record ] || fail "a refused film left a file"
echo "PASS film transitions: averages, black, white, wipes, exact lengths, no gap and no click, voices in place, 40 parts, $bad refusals"
