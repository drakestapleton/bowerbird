#!/bin/sh
# SPDX-License-Identifier: MIT
# Open and save glTF models with no window: places, colours, bones, shapes, movement, refusals and damaged files.
# usage: model.sh PROGRAMS_FOLDER REPOSITORY
set -eu
repo=$2
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-model.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
bird="$1/bowerbird"; model="$1/bowerbird-model"; still="$1/bowerbird-still"
fail() { echo "FAIL $*"; exit 1; }
bird() { env HOME="$d" "$bird" "$@"; }

# has FILE WORDS: the words are in the description of a .glb
has() { LC_ALL=C grep -aqF -- "$2" "$1" || fail "$(basename "$1") does not say $2"; }

# --- a model with every kind of list, through the bowerbird command ---
bird open "$repo/tests/models/parts.gltf" "$d/parts.omscene" > "$d/said"
grep -q "2 objects, 4 triangles, 6 m long at its longest side, 4 seconds of movement" "$d/said" || fail "parts: $(cat "$d/said")"
bird export "$d/parts.omscene" "$d/parts.glb" > "$d/said"
grep -q "2 objects, with its movement of 4 seconds" "$d/said" || fail "saving parts: $(cat "$d/said")"
has "$d/parts.glb" '"name":"Board","translation":[0,1,0],"rotation":[0,0,0,1],"scale":[1,1,1]'
has "$d/parts.glb" '"name":"Card \"blue\"","translation":[4,1,0]'
has "$d/parts.glb" '"max":[1,1,0],"min":[-1,-1,0]'
has "$d/parts.glb" '"baseColorFactor":[0.05,0.1,0.9,1],"metallicFactor":0.0875,"roughnessFactor":0.9125'
has "$d/parts.glb" '"path":"translation"'
has "$d/parts.glb" '"path":"rotation"'
has "$d/parts.glb" '"COLOR_0":2'
# The picture shows the board, from red to green, and the blue card.
"$still" "$repo/assets" "$d/parts.omscene" - 240 150 > "$d/parts.ppm"
tail -c 108000 "$d/parts.ppm" | od -An -v -tu1 -w3 | awk '
  $3 < 60 && $1 > $2 + 40 { red++ }  $3 < 60 && $2 > $1 + 40 { green++ }  $3 > $1 + 70 && $3 > $2 + 70 { blue++ }
  END { printf "%d red, %d green, %d blue\n", red, green, blue; exit !(red > 100 && green > 100 && blue > 600) }' > "$d/seen" || fail "colours in the picture: $(cat "$d/seen")"

# --- a JPEG and a PNG become the colours of two boards: white and orange, green and purple ---
bird open "$repo/tests/models/pictures.gltf" "$d/pictures.omscene" > /dev/null
"$still" "$repo/assets" "$d/pictures.omscene" - 240 150 > "$d/pictures.ppm"
tail -c 108000 "$d/pictures.ppm" | od -An -v -tu1 -w3 | awk '
  $1 > 140 && $2 > 140 && $3 > 130 { white++ }  $1 > 140 && $1 > $2 + 30 && $3 < 60 { orange++ }
  $2 > $1 + 50 && $2 > $3 + 50 { green++ }  $1 > $2 + 50 && $3 > $2 + 50 { purple++ }
  END { printf "%d white, %d orange, %d green, %d purple\n", white, orange, green, purple
    exit !(white > 300 && orange > 300 && green > 300 && purple > 300) }' > "$d/seen" || fail "colours of the pictures: $(cat "$d/seen")"

# --- bones and shapes ---
bird open "$repo/tests/models/SimpleSkin.gltf" "$d/skin.omscene" > /dev/null
bird export "$d/skin.omscene" "$d/skin.glb" > /dev/null
has "$d/skin.glb" '"JOINTS_0"'
has "$d/skin.glb" '"inverseBindMatrices"'
bird open "$repo/tests/models/SimpleMorph.gltf" "$d/shape.omscene" > /dev/null
bird export "$d/shape.omscene" "$d/shape.glb" > /dev/null
has "$d/shape.glb" '"targets":[{"POSITION"'
has "$d/shape.glb" '"path":"weights"'
bird open "$repo/tests/models/parts.gltf" "$d/two.omscene" size=3 start=1 animation=Climb detail=0 | grep -q ", 3 m long" || fail "size=3"

# --- saved, opened and saved again: the same description. With nothing moving, the same file ---
again=0
words() { LC_ALL=C grep -aoE '\{"asset".*"buffers":\[\{"byteLength":[0-9]+\}\]\}' "$1"; }
sed 's/"animations"/"extras"/' "$repo/tests/models/parts.gltf" > "$d/calm.gltf"
bird open "$d/calm.gltf" "$d/calm.omscene" > /dev/null
bird export "$d/calm.omscene" "$d/calm.glb" > /dev/null
for name in calm parts skin shape; do
  bird open "$d/$name.glb" "$d/$name-2.omscene" > /dev/null
  bird export "$d/$name-2.omscene" "$d/$name-2.glb" > /dev/null
  words "$d/$name.glb" > "$d/first"; words "$d/$name-2.glb" > "$d/second"
  [ -s "$d/first" ] || fail "$name has no description"
  if [ $name != skin ]; then cmp "$d/first" "$d/second" || fail "$name changed when it was opened and saved"; fi
  if [ $name = calm ]; then cmp "$d/calm.glb" "$d/calm-2.glb" || fail "a still model changed when it was opened and saved"; fi
  again=$((again + 1))
done

# --- the example projects ---
for project in "$repo"/examples/*.omscene; do
  name="$(basename "$project" .omscene)"
  bird export "$project" "$d/$name.glb" > "$d/said"
  saved="$(sed -n 's/^Saved the model: \([0-9]* object\).*/\1/p' "$d/said")"
  bird open "$d/$name.glb" "$d/$name.omscene" > "$d/said"
  opened="$(sed -n 's/^Opened the model: \([0-9]* object\).*/\1/p' "$d/said")"
  [ -n "$saved" ] && [ "$saved" = "$opened" ] || fail "$name: saved $saved, opened $opened"
  again=$((again + 1))
done

# --- refusals: the code, and no file left behind ---
refused=0
refuse() {
  code=$1; shift
  got=0
  bird "$@" > /dev/null 2>&1 || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $*"
  [ ! -e "$d/no.omscene" ] && [ ! -e "$d/no.glb" ] || fail "a refusal left a file: $*"
  refused=$((refused + 1))
}
parts="$repo/tests/models/parts.gltf"
change() { sed "$1" "$parts" > "$d/changed.gltf"; cmp -s "$parts" "$d/changed.gltf" && fail "nothing changed: $1"; return 0; }
: > "$d/there.omscene"; : > "$d/there.glb"; : > "$d/empty.glb"
refuse 2 open "$parts"
refuse 2 open "$parts" "$d/no.scene"
refuse 2 open "$parts" "$d/no.omscene" size=0
refuse 2 open "$parts" "$d/no.omscene" size=1x
refuse 2 open "$parts" "$d/no.omscene" bogus=1
refuse 2 open "$parts" "$d/no.omscene" animation=Dance
refuse 2 export "$d/parts.omscene" "$d/no.gltf"
refuse 3 open "$parts" "$d/there.omscene"
refuse 3 export "$d/parts.omscene" "$d/there.glb"
refuse 40 export "$parts" "$d/no.glb"
refuse 54 open "$d/none.glb" "$d/no.omscene"
refuse 54 open "$d/empty.glb" "$d/no.omscene"
refuse 54 open "$repo/README.md" "$d/no.omscene"
change 's/"KHR_mesh_quantization"/"KHR_draco_mesh_compression"/'; refuse 55 open "$d/changed.gltf" "$d/no.omscene"
bird open "$d/changed.gltf" "$d/no.omscene" 2>&1 | grep -q KHR_draco_mesh_compression || fail "the missing extension is not named"
change 's/"version": "2.0"/"version": "1.0"/'; refuse 55 open "$d/changed.gltf" "$d/no.omscene"
change 's/"count": 4,/"count": 4294967295,/'; refuse 54 open "$d/changed.gltf" "$d/no.omscene"
change 's/"byteOffset": 8,/"byteOffset": 18446744073709551608,/'; refuse 54 open "$d/changed.gltf" "$d/no.omscene"
change 's/"byteStride": 12/"byteStride": 252/'; refuse 54 open "$d/changed.gltf" "$d/no.omscene"
change 's/"uri": "[^"]*"/"uri": "..\/parts.bin"/'; refuse 54 open "$d/changed.gltf" "$d/no.omscene"
change 's/"mesh": 1,/"mesh": 1, "children": [1],/'; refuse 54 open "$d/changed.gltf" "$d/no.omscene"
cmp -s "$d/there.omscene" "$d/empty.glb" && cmp -s "$d/there.glb" "$d/empty.glb" || fail "a file that was there changed"

# --- damaged files: cut short, or with one part overwritten. Opened or refused, never stopped by a fault ---
size="$(wc -c < "$d/parts.glb" | tr -d ' ')"
damaged=0
k=0
while [ $k -lt 120 ]; do
  k=$((k + 1))
  at=$(((k * 7919) % size))
  if [ $((k % 3)) = 0 ]; then
    head -c "$at" "$d/parts.glb" > "$d/hurt.glb"
  else
    { head -c "$at" "$d/parts.glb"; printf '%s' "$((k * 31))"; tail -c "+$((at + 5))" "$d/parts.glb"; } > "$d/hurt.glb"
  fi
  got=0
  "$model" open "$d/hurt.glb" "$d/hurt.omscene" > /dev/null 2>&1 || got=$?
  case $got in
    0) [ -s "$d/hurt.omscene" ] || fail "no project for damaged file $k" ;;
    54 | 55) [ ! -e "$d/hurt.omscene" ] || fail "damaged file $k left a project" ;;
    *) fail "damaged file $k stopped the program with $got" ;;
  esac
  rm -f "$d/hurt.omscene"
  damaged=$((damaged + 1))
done
echo "PASS glTF models: places, colours, pictures, bones, shapes and movement, $again saved and opened again, $refused refusals, $damaged damaged files"
