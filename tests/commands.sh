#!/bin/sh
# SPDX-License-Identifier: MIT
# Refusals of the bowerbird command. No model is read and no picture is drawn.
# usage: commands.sh PATH_TO_BOWERBIRD
set -eu
bird=$1
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-commands.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
: > "$d/there.png"; : > "$d/there.wav"; : > "$d/there.srt"
count=0
want() {
  code=$1; shift
  got=0
  env -u BOWERBIRD_ENGINE BOWERBIRD_MODELS="$d/none" BOWERBIRD_HOST="$host" HOME="$d" \
    "$bird" "$@" >/dev/null 2>&1 </dev/null || got=$?
  if [ "$got" != "$code" ]; then echo "FAIL expected $code, got $got: $*"; exit 1; fi
  count=$((count + 1))
}
host=
want 2
want 2 bogus
want 2 picture
want 2 picture "$d/a.jpg" "a cat"
want 3 picture "$d/there.png" "a cat"
want 3 picture "$d/no-folder/a.png" "a cat"
want 2 picture "$d/a.png" ""
want 2 picture "$d/a.png" "<a style file>"
want 2 picture "$d/a.png" "a cat" 100x100
want 2 picture "$d/a.png" "a cat" 1536x1536
want 2 picture "$d/a.png" "a cat" 512x512 12z
want 21 picture "$d/a.png" "a cat" 512x512 12
want 2 say "$d/a.wav"
want 2 say "$d/a.png" "Hello."
want 3 say "$d/there.wav" "Hello."
want 2 captions "$d/none.mp4" "$d/a.png"
want 3 captions "$d/none.mp4" "$d/there.srt"
want 30 captions "$d/none.mp4" "$d/a.srt"
want 2 check "$d/there.png"
want 42 check "$d/none.mp4"
want 42 check "$d/none.mp4" again "$d"
want 2 check "$d/there.png" again
want 0 voices
speak="$(dirname "$bird")/bowerbird-speak"
read_as() {
  got="$("$speak" --read "$1")" || { echo "FAIL cannot read: $1"; exit 1; }
  if [ "$got" != "$2" ]; then echo "FAIL read '$1' as: $got"; exit 1; fi
}
if [ -x "$speak" ]; then
  read_as "It's 2.7 seconds." "It's two point seven seconds."
  read_as '"1,024 pixels" for $5 (93%)!' "one thousand twenty four pixels for five dollars, ninety three percent!"
  read_as "In 2026: 1000000 well-known 3D things & #1..." "In two thousand twenty six:
one million well known three D things and number one."
  read_as "One sentence that is quite long, with a pause in it, and more than eighty letters. Then a short one." "One sentence that is quite long, with a pause in it,
and more than eighty letters. Then a short one."
  if "$speak" --read "Привет" >/dev/null 2>&1; then echo "FAIL read letters it does not know"; exit 1; fi
fi
host="-oProxyCommand=touch $d/ran"
want 2 picture "$d/a.png" "a cat"
if [ -e "$d/ran" ]; then echo "FAIL a host setting ran a command"; exit 1; fi
if [ "$(ls "$d" | wc -l | tr -d ' ')" != 3 ]; then echo "FAIL a refusal left a file"; ls "$d"; exit 1; fi
echo "PASS bowerbird command: $count refusals and listings, no file left behind"
