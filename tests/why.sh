#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# A project that does not open: the message has to say which object and which value, or what kind of file it is instead.
# usage: why.sh FOLDER_WITH_THE_PROGRAMS REPOSITORY
set -eu
still="$(cd "$1" && pwd)/bowerbird-still"; model="$(cd "$1" && pwd)/bowerbird-model"
repo="$(cd "$2" && pwd)"
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-why.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
fail() { echo "FAIL why: $*"; exit 1; }
good="$repo/examples/Glass.omscene"
size=$(wc -c < "$good" | tr -d ' ')
count=0
# says WORDS: the file $d/p does not open, and the message has these words
says() {
  got=0; "$still" "$repo/assets" "$d/p" - 96 64 > "$d/out" 2> "$d/said" || got=$?
  [ "$got" = 4 ] && [ ! -s "$d/out" ] && [ "$(wc -l < "$d/said" | tr -d ' ')" = 1 ] || fail "$1: exit $got, $(cat "$d/said")"
  grep -qF -- "$1" "$d/said" || fail "wanted: $1. It said: $(cat "$d/said")"
  count=$((count + 1))
}
# wrong BYTE EIGHT_BYTES_IN_OCTAL WORDS: the good project with one other number
wrong() {
  cp "$good" "$d/p"
  # shellcheck disable=SC2059
  printf "$2" | dd of="$d/p" bs=1 seek="$1" conv=notrunc 2>/dev/null
  says "$3"
}
o='\000\000\000\000\000\000\000'
wrong 16 '\364\001\000\000\000\000\000\000' 'the picture of the film: 500 at byte 16 cannot be right. It can be 0 to 120.'
wrong 152 '\000\000\000\000\000\100\177\100' 'In the camera: 500 at byte 152 cannot be right.'
wrong 8 "\\143$o" 'The object that is selected, number 100, is not in the project.'
wrong 192 '\000\312\232\073\000\000\000\000' 'In the count of objects: 1000000000 at byte 192 cannot be right.'
wrong 200 "\\050$o" 'Object 1 of 8, its kind and size: 40 at byte 200 cannot be right.'
wrong 208 "\\007$o" 'Object 1 of 8, its kind and size: 7 at byte 208 cannot be right.'
wrong 224 '\000\020\245\324\350\000\000\000' 'Object 1 of 8: It says that it has 1000000000000 points and 1024 triangles.'
wrong 264 "\\000$o" 'Object 1 of 8, where it stands, its size and its moves: 0 at byte 264 cannot be right.'
wrong 5200 '\000\000\000\000\000\000\370\177' 'Object 1 of 8, its points: something that is no number at byte 5200 cannot be right.'
wrong 5128 '\000\000\000\260\216\360\373\301' 'Object 1 of 8, its points: -7500000000 at byte 5128 cannot be right.'
wrong 18600 '\321\057\001\000\000\000\000\000' 'Object 1 of 8, its triangles: 77777 at byte 18600 cannot be right.'
wrong $((size - 8)) '\000\000\000\000\000\000\051\100' "Object 8 of 8 (Porcelain ball), what it is made of: 12.5 at byte $((size - 8)) cannot be right."
wrong $((size - 16)) "\\011$o" "Object 8 of 8 (Porcelain ball), what it is made of: 9 at byte $((size - 16)) cannot be right."
head -c $((size / 2)) "$good" > "$d/p"; says 'The file ends too early, in object 4 of 8.'
head -c $((size - 3)) "$good" > "$d/p"; says 'The file ends too early, in object 8 of 8 (Porcelain ball).'
head -c 100 "$good" > "$d/p"; says 'The file ends too early. It was probably not copied or saved to the end.'
{ cat "$good"; printf 'abc'; } > "$d/p"; says "the file goes on after it, from byte $size."
{ printf 'OMSCN018'; tail -c +9 "$good"; } > "$d/p"; says 'Its format is 18, and this one reads 1 to 17.'
{ printf 'OMSCN0x6'; tail -c +9 "$good"; } > "$d/p"; says 'The number of its format, in bytes 7 and 8, is damaged.'
: > "$d/p"; says 'The file is empty.'
printf 'time day\nball at=0,0\n' > "$d/p"; says 'make a project of it first: bowerbird build'
printf 'glTF\002\000\000\000\000\001\000\000' > "$d/p"; says 'It is a 3D model. Make a project of it first: bowerbird open'
head -c 4000 "$repo/docs/bird.jpg" > "$d/p"; says 'This is not a Bowerbird project.'
if grep -q 'text\|model' "$d/said"; then fail "a photo was called a text or a model"; fi
rm "$d/p"; says 'That file is not there, or it cannot be read.'
if [ -x "$model" ]; then
  # The export is another program. It says the same.
  cp "$good" "$d/p"; printf '\050' | dd of="$d/p" bs=1 seek=200 conv=notrunc 2>/dev/null
  got=0; "$model" export "$d/p" "$d/new.glb" > /dev/null 2> "$d/said" || got=$?
  [ "$got" = 40 ] && [ ! -e "$d/new.glb" ] && grep -q 'Object 1 of 8, its kind and size: 40 at byte 200' "$d/said" || fail "export: exit $got, $(cat "$d/said")"
  count=$((count + 1))
fi
# Every example still opens.
for p in "$repo"/examples/*.omscene; do "$still" - "$p" > /dev/null || fail "$p does not open"; done
echo "PASS a project that does not open: $count files, each message names the object and the value, or what the file is"
