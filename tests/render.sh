#!/bin/sh
# SPDX-License-Identifier: MIT
# Render the example projects with no window, and check that a sky changes the picture the same way every time.
# usage: render.sh PATH_TO_BOWERBIRD_STILL REPOSITORY
set -eu
still=$1
repo=$2
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-render.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
count=0
for project in "$repo"/examples/*.omscene; do
  "$still" "$repo/assets" "$project" - 240 150 > "$d/plain.ppm"
  test "$(wc -c < "$d/plain.ppm" | tr -d ' ')" = 108015
  count=$((count + 1))
done
# A small sky: 64 by 64, one flat color.
{ printf 'P6\n64 64\n255\n'; head -c 12288 /dev/zero | tr '\0' 'y'; } > "$d/sky.ppm"
project="$repo/examples/Rigged.omscene"
"$still" "$repo/assets" "$project" - 240 150 > "$d/plain.ppm"
"$still" "$repo/assets" "$project" "$d/sky.ppm" 240 150 > "$d/a.ppm"
"$still" "$repo/assets" "$project" "$d/sky.ppm" 240 150 > "$d/b.ppm"
cmp "$d/a.ppm" "$d/b.ppm"
if cmp -s "$d/a.ppm" "$d/plain.ppm"; then echo "FAIL the sky changed nothing"; exit 1; fi
refuse() {
  got=0
  "$still" "$@" >/dev/null 2>&1 || got=$?
  test "$got" = "$code" || { echo "FAIL expected $code, got $got"; exit 1; }
}
code=2; refuse "$repo/assets" "$project" - 32 150
code=3; refuse "$d" "$project" - 240 150
code=4; refuse "$repo/assets" "$d/sky.ppm" - 240 150
code=5; refuse "$repo/assets" "$project" "$project" 240 150
echo "PASS $count example projects rendered with no window, sky repeatable, 4 refusals"
