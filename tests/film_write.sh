#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# bowerbird write: words on a plain grey film, read back from the finished pictures: where they are, when they come and go, and their colour.
# usage: film_write.sh PROGRAMS_FOLDER REPOSITORY   (needs ffmpeg and ffprobe, no model)
set -eu
if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  echo "NOT_RUN words on the picture: ffmpeg is not on this computer"
  exit 0
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-write.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
mkdir "$work/programs" "$work/films"
cp "$1/bowerbird" "$1/bowerbird-film" "$work/programs/"
ln -s "$2/assets" "$work/assets"
B="$work/programs/bowerbird"
cd "$work/films"
fail() { echo "FAIL words on the picture: $1" >&2; exit 1; }
ffmpeg -v error -nostdin -f lavfi -i "color=0x606060:s=640x360:r=30:d=3" -f lavfi -i "sine=440:d=3" -c:v libx264 -crf 10 -pix_fmt yuv420p -c:a aac grey.mp4
# bright SECOND LEFT TOP WIDTH HEIGHT: how many pixels of that box are much lighter than the grey
bright() { ffmpeg -v error -nostdin -ss "$1" -i new.mp4 -frames:v 1 -vf "crop=$4:$5:$2:$3" -f rawvideo -pix_fmt gray - | od -An -v -tu1 -w1 | awk '$1 > 150 { n++ } END { print n + 0 }'; }
write() { rm -f new.mp4 new.mp4.record; printf '%s\n' "$@" > words.txt; "$B" write grey.mp4 words.txt new.mp4 2> said.txt || fail "refused: $(cat said.txt)"; }

write '# a note for people' '0.5 2.5 at=10,20 size=10 typed=1 | wwwwwwwwww' '' '1 2 at=50,80 size=12 bold middle | HERE'
[ "$(bright 0.3 0 0 640 360)" = 0 ] || fail "words before their time"
few=$(bright 0.8 0 0 640 180); more=$(bright 1.2 0 0 640 180); all=$(bright 1.8 0 0 640 180)
[ "$few" -gt 20 ] && [ "$more" -gt "$few" ] && [ "$all" -gt "$more" ] || fail "typed words do not grow: $few $more $all"
[ "$(bright 1.8 0 0 60 180)" = 0 ] || fail "words left of their place"
left=$(bright 1.5 160 240 160 100); right=$(bright 1.5 320 240 160 100)
[ "$left" -gt 100 ] && [ "$right" -gt 100 ] || fail "words that are not in the middle: $left $right"
[ "$(bright 2.2 0 200 640 160)" = 0 ] || fail "words after their time"
[ "$(bright 2.8 0 0 640 360)" = 0 ] || fail "typed words after their time"
got=$(ffprobe -v error -count_frames -select_streams v -show_entries stream=nb_read_frames -of csv=p=0 new.mp4)
[ "$got" = 90 ] || fail "the film has $got pictures, not 90"
ffprobe -v error -select_streams a -show_entries stream=codec_name -of csv=p=0 new.mp4 | grep -q aac || fail "the sound is gone"
"$B" check new.mp4 again > said.txt 2>&1 || fail "check again: $(cat said.txt)"

# A fade: weak at first, full in the middle.
write '0 3 at=50,50 size=30 fade=1 bold middle | M'
weak=$(bright 0.2 0 0 640 360); full=$(bright 1.5 0 0 640 360)
[ "$weak" -lt "$full" ] || fail "no fade: $weak $full"
# The colour is the one that was asked for: red and no green.
write '0 3 at=50,50 size=50 bold middle colour=#ff0000 | I'
ffmpeg -v error -nostdin -ss 1 -i new.mp4 -frames:v 1 -vf crop=4:4:318:178 -f rawvideo -pix_fmt rgb24 - | od -An -v -tu1 -w3 | awk '$1 < 200 || $2 > 60 || $3 > 60 { bad = 1 } END { exit bad }' || fail "red words are not red"

count=0
no() {
  want=$1; shift; count=$((count + 1)); got=0
  rm -f new.mp4 new.mp4.record; printf '%s\n' "$@" > words.txt
  "$B" write grey.mp4 words.txt new.mp4 2> said.txt || got=$?
  [ "$got" = 49 ] || fail "expected 49, got $got: $*"
  grep -qF -- "$want" said.txt || fail "expected '$want', got: $(cat said.txt)"
  [ ! -e new.mp4 ] && [ ! -e new.mp4.record ] || fail "a refusal left a file: $*"
}
no 'line 2 ' '0 1 | good' '1 | no end'
no 'line 1 ' '0 1 no bar'
no 'line 1 ' '0 1 |'
no 'line 1 ' '2 1 | backwards'
no 'line 1 ' '1 1 | no time at all'
no 'line 1 ' '0 1 typed=2 | too slow'
no 'line 1 ' '0 1 fade=0.6 | two fades do not fit'
no 'line 1 ' '0 1 at=101,5 | outside'
no 'line 1 ' '0 1 at=5 | half a place'
no 'line 1 ' '0 1 size=0 | nothing'
no 'line 1 ' '0 1 size=51 | huge'
no 'line 1 ' '0 1 colour=red | a name'
no 'line 1 ' '0 1 blink | unknown'
no 'line 1 ' '0 1 | {\an8} an order'
no 'line 1 ' '0 1 | c:\path'
no 'line 1 ' '-1 1 | before the film'
no 'no words' '# only a note'
[ "$(ls | tr '\n' ' ')" = "grey.mp4 said.txt words.txt " ] || fail "files were left behind: $(ls)"
echo "PASS words on the picture: place, time, typing, fades, colour, sound kept, made again the same, $count refusals"
