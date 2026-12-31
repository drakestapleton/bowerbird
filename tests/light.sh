#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# The realistic look from the command line: the same bytes however many programs share the work and in any order,
# the quick look untouched by it, and refusals.
# usage: light.sh PATH_TO_BOWERBIRD_STILL REPOSITORY
set -eu
still=$1
repo=$2
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-light.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
fail() { echo "FAIL realistic look: $1" >&2; exit 1; }
glass="$repo/examples/Glass.omscene"
real() { "$still" "$repo/assets" "$@"; }

# Three kinds of light: a studio with glass and lamps, the night sky, the sea at sunset.
for name in Glass Flight Sunset; do
  real "$repo/examples/$name.omscene" - 96 64 light=real samples=4 > "$d/$name.ppm"
  [ "$(wc -c < "$d/$name.ppm" | tr -d ' ')" = 18445 ] || fail "$name has the wrong size"
done

# One picture: all processors of this computer share it. One picture of a film: one program draws it alone.
real "$glass" - 96 64 light=real samples=8 blur=0 > "$d/many.ppm"
real "$glass" - 96 64 0 1 1 360 100 light=real samples=8 blur=0 > "$d/one.rgb"
tail -c 18432 "$d/many.ppm" | cmp -s - "$d/one.rgb" || fail "one program and many programs do not agree"
if command -v taskset >/dev/null 2>&1; then
  cpu=$(taskset -cp $$ | sed 's/.*: //; s/[,-].*//')
  taskset -c "$cpu" "$still" "$repo/assets" "$glass" - 96 64 light=real samples=8 blur=0 | cmp -s - "$d/many.ppm" || fail "one processor and many do not agree"
fi

# A film of 4 pictures with a moving camera and an open lens: drawn by one program, or by four in any order.
film() { real "$repo/examples/Rigged.omscene" - 96 64 "$1" "$2" 4 380 100 light=real samples=4 aperture=20 blur=80; }
film 0 1 > "$d/all.rgb"
for k in 3 1 0 2; do film "$k" 4 > "$d/$k.rgb"; done
cat "$d/0.rgb" "$d/1.rgb" "$d/2.rgb" "$d/3.rgb" | cmp -s - "$d/all.rgb" || fail "one program and four programs do not agree on a film"
[ "$(head -c 18432 "$d/all.rgb" | cksum)" != "$(tail -c 18432 "$d/all.rgb" | cksum)" ] || fail "the film stands still"

# Every word changes the picture.
real "$glass" - 96 64 light=real samples=8 > "$d/base.ppm"
for word in samples=9 aperture=50 filter=off; do
  if real "$glass" - 96 64 light=real samples=8 "$word" | cmp -s - "$d/base.ppm"; then fail "$word changes nothing"; fi
done
real "$glass" - 96 64 light=real samples=8 aperture=50 focus=60 > "$d/near.ppm"
if real "$glass" - 96 64 light=real samples=8 aperture=50 | cmp -s - "$d/near.ppm"; then fail "focus= changes nothing"; fi

# light=quick is the look without any of this.
real "$glass" - 96 64 > "$d/plain.ppm"
real "$glass" - 96 64 light=quick | cmp -s - "$d/plain.ppm" || fail "light=quick differs from the quick look"

refuse() {
  code=$1; shift
  got=0; "$still" "$repo/assets" "$glass" - 96 64 "$@" >"$d/out" 2>/dev/null || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $*"
  [ ! -s "$d/out" ] || fail "a refused picture was written: $*"
}
refuse 2 light=
refuse 2 light=real1
refuse 2 light=real samples=0
refuse 2 light=real samples=x
refuse 2 light=real samples=99999
refuse 2 light=real aperture=201
refuse 2 light=real focus=5
refuse 2 light=real blur=101
refuse 2 light=real filter=on
refuse 2 light=real 96
refuse 2 samples=8

# A large picture needs about 330 MB. With less, the answer is 48 and no picture. Linux only: a Mac does not limit memory this way.
if [ "$(uname -s)" = Linux ]; then
  got=0
  (ulimit -v 250000; real "$glass" - 1920 1080 light=real samples=1) > "$d/out" 2>/dev/null || got=$?
  [ "$got" = 48 ] || fail "expected 48 with too little memory, got $got"
  [ ! -s "$d/out" ] || fail "a picture was written with too little memory"
fi
echo "PASS realistic look: 3 projects, the same bytes from one and from many programs, stills and film, every word works, 12 refusals"
