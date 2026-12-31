#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Music and small sounds: every mood and every kind measured, the moments of a film, volume= and duck, and what is refused.
# usage: music.sh PROGRAMS_FOLDER TEST_PROGRAM   (the part about films needs ffmpeg; no model)
set -eu
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-music.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
fail() { echo "FAIL music: $1" >&2; exit 1; }
B="$1/bowerbird"; T="$2"
cd "$work"
refused=0
want() {
  code=$1; shift
  got=0; "$@" >said 2>&1 || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $* : $(cat said)"
}
# refuse CODE WORDS COMMAND...: the right code, a message with these words, and no new file
refuse() {
  code=$1; words=$2; shift 2
  ls -R . > before; want "$code" "$@"; ls -R . > after
  grep -q "$words" said || fail "expected '$words', but it said: $(cat said)"
  cmp -s before after || fail "a refusal left a file: $*"
  refused=$((refused + 1))
}
touch said before after

# Every mood: the WAV is sound, every written note is in it, and the tune fits its chords.
moods="lonely tender warm playful wonder calm tense bright"
for m in $moods; do
  want 0 "$B" music $m.wav seconds=16 mood=$m
  "$T" $m.wav $m.wav.none >/dev/null 2>&1 && fail "the test program passes without notes"
  "$T" $m.wav $m.notes.txt > found || fail "$m: $(cat found)"
  [ "$(wc -c < $m.wav | tr -d ' ')" = $((44 + 16 * 192000)) ] || fail "$m: the length is wrong"
  grep -q "^mood $m$" $m.notes.txt || fail "$m: the notes name another mood"
done
[ "$(for m in $moods; do cksum < $m.wav; done | sort -u | wc -l | tr -d ' ')" = 8 ] || fail "two moods are the same"
want 0 "$B" music again.wav "warm 16"; cmp again.wav warm.wav || fail "the same words give other bytes"
want 0 "$B" music other.wav 16 warm seed=2; if cmp -s other.wav warm.wav; then fail "another seed changes nothing"; fi
"$T" other.wav other.notes.txt > found || fail "seed 2: $(cat found)"
want 0 "$B" music fast.wav 10 playful tempo=140
"$T" fast.wav fast.notes.txt > found || fail "tempo: $(cat found)"
# The test program notices one wrong note, and one jump.
sed '/^tune/,$ s/ D\([0-9]\)$/ Eb\1/' warm.notes.txt > wrong.txt
if "$T" warm.wav wrong.txt >/dev/null; then fail "a wrong note was not noticed"; fi
{ head -c 1000000 warm.wav; printf '\377\177\377\177'; tail -c +1000005 warm.wav; } > jump.wav
if "$T" jump.wav warm.notes.txt >/dev/null; then fail "a jump was not noticed"; fi

# Moments.
printf '# a film\n0 lonely quiet\n4.5 build\n\n8 warm hit\n12.25 quiet\n17.5 end\n' > moments.txt
want 0 "$B" music film.wav 21 beats=moments.txt
"$T" film.wav film.notes.txt > found || fail "moments: $(cat found)"
sed -n '/^sections/,/^$/p' film.notes.txt | awk '/^[0-9]/ { print $1 }' | tr '\n' ' ' > places
[ "$(cat places)" = "0.000 4.500 8.000 12.250 17.500 " ] || fail "the moments are not where they were asked for: $(cat places)"
sed -n '/^chords/,/^$/p' film.notes.txt | awk '/^[0-9]/ { print $1 }' > begins
for at in 4.500 8.000 12.250 17.500; do grep -qx "$at" begins || fail "no chord begins at $at"; done
bad() { printf "$1" > bad.txt; refuse 56 "$2" "$B" music no.wav 20 beats=bad.txt; }
bad '0 warm\n5 bild\n' "line 2 "
bad '0 warm\n5 hit\n4 hit\n' "line 3 "
bad '0 warm\n# more\nhello\n' "line 3 "
bad '0 warm\n19.5 hit\n' "line 2 "
bad '0 warm\n10 end\n12 hit\n' "line 3 "
bad '0 warm\n5\n' "line 2 "
bad '# nothing\n' "no moments"
bad '' "no moments"
refuse 56 "could not read" "$B" music no.wav 20 beats=missing.txt

# What is refused.
for words in "4.9" "1801" "mood=sad" "tempo=39" "tempo=201" "seed=-1" "seconds=long" "loud"; do
  refuse 2 "seconds=45" "$B" music no.wav $words
done
refuse 2 ".wav" "$B" music no.mp3 10
refuse 3 "already" "$B" music warm.wav 10
refuse 3 "already" "$B" music missing/no.wav 10
echo mine > mine.notes.txt; refuse 3 "already" "$B" music mine.wav 10
[ "$(cat mine.notes.txt)" = mine ] || fail "notes that were there are gone"
refuse 2 "" "$B" music

# Every small sound.
want 0 "$B" sound; kinds=$(sed '1d; /=/d; s/^  [a-z]* *//' said)
count=0
for k in $kinds; do
  want 0 "$B" sound $k-1.wav $k
  "$T" $k-1.wav > found || fail "$k: $(cat found)"
  count=$((count + 1))
done
[ $count -ge 20 ] || fail "only $count sounds are listed"
[ "$(for k in $kinds; do cksum < $k-1.wav; done | sort -u | wc -l | tr -d ' ')" = $count ] || fail "two sounds are the same"
want 0 "$B" sound rain-2.wav "rain seconds=8"; cmp rain-1.wav rain-2.wav || fail "the same sound has other bytes"
want 0 "$B" sound sea-3.wav sea seconds=3.5
[ "$(wc -c < sea-3.wav | tr -d ' ')" = $((44 + 672000)) ] || fail "seconds= of a sound is wrong"
refuse 2 "not a sound" "$B" sound no.wav trumpet
refuse 2 "seconds=" "$B" sound no.wav rain seconds=601
refuse 2 "seconds=" "$B" sound no.wav rain seconds=0
refuse 2 "kind" "$B" sound no.wav
refuse 3 "already" "$B" sound rain-1.wav rain

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "PASS music: 8 moods, every written note found, $count sounds, $refused refusals. NOT_RUN loudness and films: ffmpeg is not on this computer"
  exit 0
fi

# Loudness as television measures it, by a program that is not ours.
for m in $moods; do
  ffmpeg -hide_banner -nostdin -nostats -i $m.wav -af ebur128=peak=true:framelog=quiet -f null - 2>&1 | tail -14 > loud
  awk '/ I:/ { i = $2 } /Peak:/ { p = $2 } END { exit !(i > -16.6 && i < -15.4 && p < -1) }' loud || fail "$m: the loudness is wrong: $(grep -E ' I:|Peak:' loud | tr '\n' ' ')"
done

# Films: a steady tone stands for the music, so its strength can be read off.
ffmpeg -v error -nostdin -f lavfi -i "color=navy:s=160x128:d=0.1" -frames:v 1 card.png
cp card.png volume=40.png
ffmpeg -v error -nostdin -f lavfi -i "sine=f=1000:d=12:r=48000" -af "volume=1.6,pan=stereo|c0=c0|c1=c0" tone.wav
ffmpeg -v error -nostdin -f lavfi -i "aevalsrc='0.3*sin(2*PI*180*t)*gt(sin(2*PI*2.2*t),-0.4)':d=3:s=48000" -ac 1 voice.wav
ffmpeg -v error -nostdin -f lavfi -i "color=red:s=160x128:r=30:d=3" -i voice.wav -shortest -c:v libx264 -pix_fmt yuv420p -c:a aac talk.mp4
# levels FILM: the strength of the tone in every tenth of a second
levels() {
  ffmpeg -v error -nostdin -i "$1" -af "bandpass=f=1000:width_type=q:w=8,asetnsamples=4800,astats=metadata=1:reset=1,ametadata=print:key=lavfi.astats.Overall.RMS_level:file=-" -f null - |
    sed -n 's/.*RMS_level=//p' | sed 's/-inf/-99/'
}
film() { want 0 "$B" film "$@"; }
film plain.mp4 160x128 card.png@11 sound=tone.wav@0
film half.mp4 160x128 card.png@11 sound=tone.wav@0 volume=50
film back.mp4 160x128 card.png@11 sound=tone.wav@0 duck sound=voice.wav@3 volume=1
film clip.mp4 160x128 card.png@3 talk.mp4 card.png@5 sound=tone.wav@0 volume=100 duck
film many.mp4 160x128 card.png@11 sound=tone.wav@0 volume=60 duck sound=sea-3.wav@1 duck volume=30 sound=voice.wav@3 sound=voice.wav@7 volume=120
film named.mp4 160x128 volume=40.png@1 volume=40.png
levels plain.mp4 > plain; levels half.mp4 > half; levels back.mp4 > back; levels clip.mp4 > clip
paste plain half | awk 'NR > 3 && NR < 107 { d = $2 - $1; if (d > -5.9 || d < -6.15) bad = 1 } END { exit bad }' || fail "volume=50 is not half"
# Steady before the voice, three tenths while it speaks, steady again after it, and never a jump on the way.
for f in back clip; do
  paste plain $f | awk -v f=$f 'NR > 3 && NR < 107 {
    d = $2 - $1; t = NR / 10; step = d - last; if (step < 0) step = -step
    if (NR > 4 && step > 4) { print "a jump of " step " dB at " t; bad = 1 }
    if ((t < 2.4 || t > 8.6) && (d < -0.6 || d > 0.6)) { print "not steady at " t ": " d; bad = 1 }
    if (f == "back" && t > 3.7 && t < 5.9 && (d > -9.5 || d < -11)) { print "not low enough at " t ": " d; bad = 1 }
    if (f == "clip" && t > 3.9 && t < 5.9 && d > -8) { print "not low enough at " t ": " d; bad = 1 }
    last = d } END { exit bad }' > found || fail "duck in $f: $(head -3 found)"
done
film late.mp4 160x128 card.png@1 talk.mp4 card.png@5 sound=tone.wav@6 duck
levels late.mp4 | awk '$1 > -40 { print NR; exit }' > first
awk '{ exit !($1 >= 60 && $1 <= 62) }' first || fail "a recording at 6 seconds begins in tenth $(cat first)"
film long.mp4 160x128 card.png@4 sound=tone.wav@0 duck sound=film.wav@0 volume=20 sound=voice.wav@2
for f in half back clip many long; do
  a=$(ffprobe -v error -select_streams a -show_entries stream=duration -of csv=p=0 $f.mp4 | tr -d ,); v=$(ffprobe -v error -select_streams v -show_entries stream=duration -of csv=p=0 $f.mp4 | tr -d ,)
  awk -v a="$a" -v v="$v" 'BEGIN { d = a - v; exit !(d < 0.03 && d > -0.03) }' || fail "$f: the sound lasts $a and the picture $v"
done
for f in half back clip many named; do
  want 0 "$B" check $f.mp4 again; grep -q "byte for byte" said || fail "$f: $(cat said)"
done
[ "$(grep '^word ' many.mp4.record | cut -d' ' -f2- | tr '\n' ' ')" = "film many.mp4 160x128 card.png@11 sound=tone.wav@0 volume=60 duck sound=sea-3.wav@1 duck volume=30 sound=voice.wav@3 sound=voice.wav@7 volume=120 " ] || fail "the record misses a word"
mix="right after the sound"
no() { words=$1; shift; refuse 2 "$words" "$B" film no.mp4 160x128 "$@"; }
no "$mix" card.png@2 volume=40
no "$mix" card.png@2 duck
no "$mix" card.png@2 sound=tone.wav volume=0
no "$mix" card.png@2 sound=tone.wav volume=401
no "$mix" card.png@2 sound=tone.wav volume=4x
no "$mix" card.png@2 sound=tone.wav volume=
no "$mix" card.png@2 sound=tone.wav volume=40 volume=30
no "$mix" card.png@2 sound=tone.wav duck duck sound=voice.wav
no "$mix" sound=tone.wav card.png@2 duck sound=voice.wav
no "needs a voice" card.png@2 sound=tone.wav duck
no "needs a voice" card.png@2 sound=tone.wav duck sound=voice.wav duck
echo "PASS music: 8 moods at their loudness, every written note found in the sound, moments on their second, $count sounds, volume and duck measured and made again, $refused refusals, no file left behind"
