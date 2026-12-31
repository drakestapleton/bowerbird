#!/bin/sh
# SPDX-License-Identifier: MIT
# The record beside a film: SHA-256 against sha256sum, records of shot, film and titles, making them again, and every kind of change caught.
# usage: film_record.sh PROGRAMS_FOLDER REPOSITORY SUM_PROGRAM   (needs ffmpeg and ffprobe, no model)
set -eu

work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-record.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
fail() { echo "FAIL film record: $1" >&2; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then sum() { sha256sum | cut -c1-64; }; else sum() { shasum -a 256 | cut -c1-64; }; fi

# Lengths round every edge of a block of 64 and of the megabyte that is read at a time.
head -c 3000000 /dev/urandom > "$work/bytes"
sizes=0
for n in 0 1 55 56 57 63 64 65 119 120 127 128 129 1048575 1048576 1048577 1048631 1048632 2097152 3000000; do
  [ "$(head -c $n "$work/bytes" | "$3")" = "$(head -c $n "$work/bytes" | sum)" ] || fail "the SHA-256 of $n bytes is wrong"
  sizes=$((sizes + 1))
done
if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  echo "PASS SHA-256 of $sizes lengths. NOT_RUN film record: ffmpeg is not on this computer"
  exit 0
fi

mkdir "$work/programs" "$work/films" "$work/far away"
cp "$1/bowerbird" "$1/bowerbird-still" "$1/bowerbird-film" "$work/programs/"
ln -s "$2/assets" "$work/assets"
B="$work/programs/bowerbird"
cd "$work/films"
want() {
  code=$1; shift
  got=0; "$@" >"$work/said" 2>&1 || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $* : $(cat "$work/said")"
}
says() { grep -q "$1" "$work/said" || fail "expected '$1', but it said: $(cat "$work/said")"; }
line() { grep "^$1 " "$2.record" | cut -d' ' -f2-; }
# seal RECORD: what somebody who knows how would do after changing it
seal() { grep -v '^seal ' "$1" > "$work/open"; { cat "$work/open"; echo "seal $(sum < "$work/open")"; } > "$1"; }
# flip FILE OFFSET: change one bit
flip() {
  old=$(od -An -tu1 -j "$2" -N 1 "$1" | tr -d ' ')
  printf "$(printf '\\%03o' $((old ^ 1)))" | dd of="$1" bs=1 seek="$2" conv=notrunc 2>/dev/null
}

ffmpeg -v error -nostdin -f lavfi -i "color=red:s=200x120:d=0.1" -frames:v 1 card.png
ffmpeg -v error -nostdin -f lavfi -i "testsrc2=s=160x90:r=25:d=1" -f lavfi -i "sine=f=440:d=1" -shortest -c:v libx264 -pix_fmt yuv420p -c:a aac "../far away/my clip.mp4"
ffmpeg -v error -nostdin -f lavfi -i "sine=f=880:d=1" voice.wav
printf '1\n00:00:00,100 --> 00:00:01,400\nA few words.\n\n' > words.srt
cp "$2/examples/Shapes.omscene" .

# One record for each command, true to the finished file, with names but no folders.
want 0 "$B" shot "$work/films/Shapes.omscene" shot.mp4 128x224 seconds=0.5 turn=-40
want 0 "$B" film "$work/films/cut.mp4" 270x480 black=0.2 card.png@1in fade=0.4 "../far away/my clip.mp4@0.2-0.9" shot.mp4 "../far away/my clip.mp4" sound=voice.wav@0.5
want 0 "$B" titles cut.mp4 words.srt titled.mp4
for film in shot cut titled; do
  [ "$(line film $film.mp4)" = "$(sum < $film.mp4) $film.mp4" ] || fail "$film.mp4: the sum of the film is wrong"
  frames=$(ffprobe -v error -count_frames -select_streams v -show_entries stream=nb_read_frames -of csv=p=0 $film.mp4 | tr -d '\n,')
  [ "$(line frames $film.mp4)" = "$frames" ] || fail "$film.mp4: the number of pictures is wrong"
  [ "$(line size $film.mp4)" = "$(ffprobe -v error -select_streams v -show_entries stream=width,height -of csv=p=0:s=x $film.mp4 | tr -d '\n')" ] || fail "$film.mp4: the size is wrong"
  [ "ffmpeg $(line ffmpeg $film.mp4)" = "$(ffmpeg -version | head -1 | sed 's/ Copyright.*//')" ] || fail "$film.mp4: the ffmpeg line is wrong"
  if grep -q / $film.mp4.record; then fail "$film.mp4: a folder is in the record"; fi
  line program $film.mp4 | while read -r hex name; do
    [ "$hex" = "$(sum < "$work/programs/$name")" ] || fail "$film.mp4: the sum of $name is wrong"
  done
  line art $film.mp4 | while read -r hex name; do
    [ "$hex" = "$(sum < "$work/assets/$name")" ] || fail "$film.mp4: the sum of $name is wrong"
  done
done
[ "$(line word shot.mp4 | tr '\n' ' ')" = "shot Shapes.omscene shot.mp4 128x224 seconds=0.5 turn=-40 " ] || fail "the words of shot are wrong"
[ "$(line program shot.mp4 | cut -d' ' -f2 | tr '\n' ' ')" = "bowerbird bowerbird-still " ] || fail "the programs of shot are wrong"
[ "$(line art shot.mp4 | wc -l | tr -d ' ')" = 9 ] || fail "shot does not name what lights it"
[ "$(line input shot.mp4)" = "$(sum < Shapes.omscene) Shapes.omscene" ] || fail "the input of shot is wrong"
[ "$(line input cut.mp4 | cut -d' ' -f2-)" = "card.png
my clip.mp4
shot.mp4
my clip.mp4
voice.wav" ] || fail "the inputs of film are wrong"
[ "$(line input cut.mp4 | sed -n 2p)" = "$(sum < "../far away/my clip.mp4") my clip.mp4" ] || fail "the sum of an input is wrong"

# Asking.
want 0 "$B" check shot.mp4; says "^Yes.*unchanged"
want 0 "$B" check titled.mp4; says "^Yes.*unchanged"
want 0 "$B" check cut.mp4; says "^Yes.*not checked: my clip.mp4.$"
want 0 "$B" check cut.mp4 "../far away"; says "^Yes.*unchanged"
(cd "$work" && want 0 "$B" check films/cut.mp4 "far away")
want 42 "$B" check cut.mp4 again; says "my clip.mp4"
want 0 "$B" check shot.mp4 again; says "byte for byte"
want 0 "$B" check cut.mp4 again "../far away"; says "byte for byte"
want 0 "$B" check titled.mp4 again; says "byte for byte"
if command -v taskset >/dev/null 2>&1; then
  # Fewer processors would give other bytes. The record keeps the number of threads, so they are the same.
  one=$(taskset -cp $$ | sed 's/.*: *\([0-9]*\).*/\1/')
  want 0 taskset -c "$one" "$B" check cut.mp4 again "../far away"; says "byte for byte"
fi
# Packed with another number of threads: other bytes, and the same film to the eye and the ear.
cp cut.mp4.record "$work/kept"
sed 's/^threads .*/threads 1/' "$work/kept" > cut.mp4.record; seal cut.mp4.record
want 0 "$B" check cut.mp4 again "../far away"; says "^Yes.*match"

# A record that somebody edited, and one that was edited and sealed again but makes another film.
for change in 's/fade=0.4/fade=0.3/' 's/^frames .*/frames 1/' 's/^bowerbird record 1/bowerbird record 2/' '/^seal/d' '/^film/d' '3s/f/g/'; do
  sed "$change" "$work/kept" > cut.mp4.record
  want 45 "$B" check cut.mp4; says "changed or damaged"
done
{ cat "$work/kept"; echo more; } > cut.mp4.record
want 45 "$B" check cut.mp4; says "changed or damaged"
for change in 's/fade=0.4/fade=0.3/' 's/fade=0.4/wipe=0.4/' 's/wav@0.5/wav@0.6/'; do
  sed "$change" "$work/kept" > cut.mp4.record; seal cut.mp4.record
  want 47 "$B" check cut.mp4 again "../far away"; says "^bowerbird: No"
done
sed 's/^word film/word say/' "$work/kept" > cut.mp4.record; seal cut.mp4.record
want 45 "$B" check cut.mp4 again "../far away"
sed 's/ card.png$/ ..\/card.png/' "$work/kept" > cut.mp4.record; seal cut.mp4.record
want 45 "$B" check cut.mp4
: > cut.mp4.record; want 45 "$B" check cut.mp4
rm cut.mp4.record; want 45 "$B" check cut.mp4; says "no record"
cp "$work/kept" cut.mp4.record; want 0 "$B" check cut.mp4

# One bit of the film, first, middle and last byte, and one bit of an input.
size=$(wc -c < cut.mp4 | tr -d ' ')
for offset in 0 $((size / 2)) $((size - 1)); do
  flip cut.mp4 $offset
  want 46 "$B" check cut.mp4; says "not the film in the record"
  flip cut.mp4 $offset
done
want 0 "$B" check cut.mp4
flip voice.wav 5000
want 46 "$B" check cut.mp4; says "voice.wav"
want 46 "$B" check cut.mp4 again "../far away"; says "voice.wav"
flip voice.wav 5000
want 0 "$B" check cut.mp4 "../far away"
want 42 "$B" check none.mp4

# A record never makes a film fail. What stands in its place stays, unless it is an old record of a film that is gone.
echo "my own notes" > noted.mp4.record
want 0 "$B" film noted.mp4 same shot.mp4; says "could not be written"
[ "$(cat noted.mp4.record)" = "my own notes" ] || fail "a file of the user was written over"
rm noted.mp4 noted.mp4.record cut.mp4
want 0 "$B" film cut.mp4 same card.png@0.5
[ ! -s "$work/said" ] || fail "a film made again under its old name complains: $(cat "$work/said")"
want 0 "$B" check cut.mp4
long=$(printf '%0245d' 0).mp4
want 0 "$B" film "$long" same card.png@0.5; says "could not be written"
rm "$long"

[ "$(LC_ALL=C ls | tr '\n' ' ')" = "Shapes.omscene card.png cut.mp4 cut.mp4.record shot.mp4 shot.mp4.record titled.mp4 titled.mp4.record voice.wav words.srt " ] || fail "another file was left: $(ls)"
echo "PASS film record: SHA-256 of $sizes lengths, three commands recorded and made again, changes of film, input and record caught"
