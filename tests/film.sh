#!/bin/sh
# SPDX-License-Identifier: MIT
# The film commands, with small films: a 3D shot, clips and pictures joined with sound, captions on the picture, refusals.
# usage: film.sh PROGRAMS_FOLDER REPOSITORY   (needs ffmpeg and ffprobe, no model)
set -eu

if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  echo "NOT_RUN film commands: ffmpeg is not on this computer"
  exit 0
fi
here="$2"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-film.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
mkdir "$work/programs"
cp "$1/bowerbird" "$1/bowerbird-still" "$1/bowerbird-film" "$work/programs/"
ln -s "$here/assets" "$work/assets"
B="$work/programs/bowerbird"
cd "$work"
fail() { echo "FAIL film commands: $1" >&2; exit 1; }
# want CODE COMMAND...
want() {
  code=$1; shift
  got=0; "$@" >/dev/null 2>&1 || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $*"
}
look() { ffprobe -v error -select_streams "$1" -show_entries "$2" -of csv=p=0 "$3" | tr -d '\n,'; }
count() { ffprobe -v error -count_frames -select_streams v -show_entries stream=nb_read_frames -of csv=p=0 "$1" | tr -d '\n,'; }

want 0 "$B" shot "$here/examples/Shapes.omscene" shot.mp4 128x224 seconds=0.5 turn=-40 zoom=120
[ "$(count shot.mp4)" = 15 ] || fail "half a second is not 15 frames"
want 0 "$B" shot "$here/examples/Shapes.omscene" same.mp4 128x224 seconds=0.5 turn=-40 zoom=120
cmp shot.mp4 same.mp4 || fail "the same shot is not the same file"
first() { ffmpeg -v error -nostdin -i "$1" -frames:v 1 -f md5 -; }
[ "$(first shot.mp4)" != "$(ffmpeg -v error -nostdin -ss 0.4 -i shot.mp4 -frames:v 1 -f md5 -)" ] || fail "nothing moves"

ffmpeg -v error -nostdin -f lavfi -i "color=red:s=200x120:d=0.1" -frames:v 1 card.png
ffmpeg -v error -nostdin -f lavfi -i "testsrc2=s=160x90:r=25:d=1" -f lavfi -i "sine=f=440:d=1" -shortest -c:v libx264 -pix_fmt yuv420p -c:a aac clip.mp4
ffmpeg -v error -nostdin -f lavfi -i "sine=f=880:d=9" voice.wav
want 0 "$B" film film.mp4 270x480 card.png@0.5 shot.mp4 clip.mp4 card.png@1
[ "$(count film.mp4)" = 90 ] || fail "0.5 + 0.5 + 1 + 1 seconds are not $(count film.mp4) frames"
[ "$(look v stream=duration film.mp4)" = 3.000000 ] || fail "the length is $(look v stream=duration film.mp4)"
# A stretch of a clip, and pictures that move slowly closer and back: exact lengths, a real move, and calm steps.
want 0 "$B" film moved.mp4 270x480 card.png@1in clip.mp4@0.2-0.7 card.png@1out clip.mp4@0.3
[ "$(count moved.mp4)" = 84 ] || fail "1 + 0.5 + 1 + 0.3 seconds are not $(count moved.mp4) frames"
at() { ffmpeg -v error -nostdin -i moved.mp4 -vf "select=eq(n\\,$1)" -frames:v 1 -f md5 -; }
[ "$(at 1)" != "$(at 28)" ] || fail "the picture does not move"
want 0 "$B" film voiced.mp4 same shot.mp4 card.png@1 sound=voice.wav
want 0 "$B" film placed.mp4 same card.png@3 sound=voice.wav@0.5 sound=voice.wav@2
loud() { ffmpeg -nostdin -ss "$1" -t 0.3 -i placed.mp4 -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-*[0-9]*\).*/\1/p'; }
[ "$(loud 0.1)" -lt -60 ] || fail "a voice placed at 0.5 is heard before it"
[ "$(loud 0.8)" -gt -40 ] || fail "a voice placed at 0.5 is not heard after it"
[ "$(count voiced.mp4)" = 45 ] || fail "a voice changed the length"
[ "$(look v stream=width,height voiced.mp4)" = 128224 ] || fail "same does not keep the size"
quiet="$(ffmpeg -nostdin -i voiced.mp4 -af silencedetect=n=-40dB:d=0.3 -f null - 2>&1 | grep -c silence_start || true)"
[ "$quiet" = 0 ] || fail "the voice stops before the picture"

printf '1\n00:00:00,100 --> 00:00:02,400\nNineteen words in one caption are far too many to read at once on a phone, so they are shared out.\n\n' > words.srt
want 0 "$B" titles film.mp4 words.srt titled.mp4
[ "$(count titled.mp4)" = "$(count film.mp4)" ] || fail "captions changed the length"
[ "$(ffmpeg -v error -nostdin -ss 1 -i film.mp4 -frames:v 1 -f md5 -)" != "$(ffmpeg -v error -nostdin -ss 1 -i titled.mp4 -frames:v 1 -f md5 -)" ] || fail "no caption on the picture"

want 3 "$B" film film.mp4 same clip.mp4
want 3 "$B" titles film.mp4 words.srt titled.mp4
want 2 "$B" film new.mov same clip.mp4
want 2 "$B" film new.mp4 271x480 clip.mp4
want 2 "$B" film new.mp4 1920x1920 clip.mp4
want 2 "$B" film new.mp4 same card.png@0
want 2 "$B" film new.mp4 same words.srt
want 2 "$B" film new.mp4 same clip.mp4@0.5-0.5
want 2 "$B" film new.mp4 same clip.mp4@x-1
want 2 "$B" film new.mp4 same clip.mp4@0.5-60
want 2 "$B" film new.mp4 same card.png@in
want 42 "$B" film new.mp4 same missing.mp4
want 42 "$B" film new.mp4 same missing.png@2
want 42 "$B" film new.mp4 same card.png@1 sound=missing.wav
want 42 "$B" film new.mp4 same card.png@1 sound=voice.wav@soon
want 43 "$B" titles film.mp4 card.png new.mp4
want 40 "$B" shot words.srt new.mp4 128x224 seconds=0.5
want 2 "$B" shot "$here/examples/Shapes.omscene" new.mp4 128x224 seconds=0
want 2 "$B" shot "$here/examples/Shapes.omscene" new.mp4 128x224 turn=400
want 2 "$B" shot "$here/examples/Shapes.omscene" new.mp4 128x224 light=sun
want 2 "$B" shot "$here/examples/Shapes.omscene" new.mp4 128x224 light=real samples=0
want 2 "$B" shot "$here/examples/Shapes.omscene" new.mp4 128x224 samples=8
want 0 "$B" shot "$here/examples/Glass.omscene" real.mp4 128x128 seconds=0.5 light=real samples=2 aperture=20
[ "$(count real.mp4)" = 15 ] || fail "half a second in the realistic look is not 15 frames"
want 0 "$B" shot "$here/examples/Glass.omscene" free.mp4 128x128 seconds=0.5 light=real samples=2 aperture=20 floor=off
if cmp -s real.mp4 free.mp4; then fail "floor=off is not passed on to a film"; fi
[ ! -e new.mp4 ] && [ ! -e new.mp4.record ] || fail "a refused film left a file"
# Beside every finished film stands its record, and nothing else is left.
for made in shot same film moved voiced placed titled real free; do
  [ -s "$made.mp4.record" ] || fail "$made.mp4 has no record"
  rm "$made.mp4" "$made.mp4.record"
done
rm assets && rm -r programs
[ "$(LC_ALL=C ls | tr '\n' ' ')" = "card.png clip.mp4 voice.wav words.srt " ] || fail "another file was left: $(ls)"
echo "PASS film commands: shot, join, voice, captions, slow moves, stretches of clips, exact lengths, the realistic look, 22 refusals, only the records left behind"
