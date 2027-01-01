#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Metal, glass and lamps in glTF models: opened, saved, opened again, seen in the realistic look, and refused when a number is out of range.
# usage: materials.sh PROGRAMS_FOLDER REPOSITORY
set -eu
model="$1/bowerbird-model"; still="$1/bowerbird-still"; repo=$2
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-materials.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
fail() { echo "FAIL materials: $*" >&2; exit 1; }
six="$repo/tests/models/finish.gltf"
materials() { LC_ALL=C grep -aoE '"materials":\[.*\],"accessors"' "$1" | sed 's/"animations".*//; s/"skins".*//'; }
has() { materials "$1" | grep -qF -- "$2" || fail "$(basename "$1") does not say $2 but: $(materials "$1")"; }
hasnt() { if materials "$1" | grep -qF -- "$2"; then fail "$(basename "$1") says $2"; fi; }
version() { head -c 8 "$1"; }
# trip FILE NAME: open it and save it again
trip() {
  rm -f "$d/$2.omscene" "$d/$2.glb"
  "$model" open "$1" "$d/$2.omscene" > "$d/said" || fail "could not open $2"
  "$model" export "$d/$2.omscene" "$d/$2.glb" > /dev/null || fail "could not save $2"
}

# --- what each material becomes, with its numbers ---
trip "$six" one
[ "$(version "$d/one.omscene")" = OMSCN016 ] || fail "the project has no finishes"
for words in "It has metal, glass or lamps" "how polished comes from a picture" "bend light was left out" "thick glass was kept" "Light that is weak"; do
  grep -qF "$words" "$d/said" || fail "it does not say: $words"
done
brass='{"name":"Brass","pbrMetallicRoughness":{"baseColorFactor":[1,0.75,0.35,1],"metallicFactor":1,"roughnessFactor":0.14},"extras":{"finish":"metal"'
has "$d/one.glb" "$brass"
has "$d/one.glb" '{"name":"Window","pbrMetallicRoughness":{"baseColorFactor":[0.45,1,0.9,1],"metallicFactor":0,"roughnessFactor":0.06},"extensions":{"KHR_materials_transmission":{"transmissionFactor":1}},"extras":{"finish":"glass"'
has "$d/one.glb" '"emissiveFactor":[1,0.6,0.25],"extensions":{"KHR_materials_emissive_strength":{"emissiveStrength":12.5}},"extras":{"finish":"glow"'
has "$d/one.glb" '{"name":"Plastic","pbrMetallicRoughness":{"baseColorFactor":[0.9,0.1,0.1,1],"metallicFactor":0.435,"roughnessFactor":0.565}}'
materials "$d/one.glb" | grep -qE '"name":"Foil",[^}]*"metallicFactor":1,"roughnessFactor":0\.(2|1999|2000)[0-9]*\},"extras":\{"finish":"metal"' || fail "the foil: $(materials "$d/one.glb")"
LC_ALL=C grep -aqF '"extensionsUsed":["KHR_materials_emissive_strength","KHR_materials_transmission"]' "$d/one.glb" || fail "the extensions are not listed"

# --- opened and saved again: the same materials to the last digit ---
trip "$d/one.glb" two
materials "$d/one.glb" > "$d/a"; materials "$d/two.glb" > "$d/b"
[ -s "$d/a" ] || fail "no materials"
cmp "$d/a" "$d/b" || fail "the materials changed when they were opened and saved"
rm -f "$d/glass.glb"; "$model" export "$repo/examples/Glass.omscene" "$d/glass.glb" > /dev/null
trip "$d/glass.glb" glass-2
materials "$d/glass.glb" > "$d/a"; materials "$d/glass-2.glb" > "$d/b"
cmp "$d/a" "$d/b" || fail "the example of glass changed when it was opened and saved"
for finish in metal glass glow; do has "$d/glass.glb" "\"finish\":\"$finish\""; done

# --- nothing of this in models and projects without such materials ---
trip "$repo/tests/models/parts.gltf" parts
[ "$(version "$d/parts.omscene")" != OMSCN016 ] || fail "a plain model got a new kind of project"
for project in Rigged Flight Shapes; do
  rm -f "$d/$project.glb"; "$model" export "$repo/examples/$project.omscene" "$d/$project.glb" > /dev/null
  trip "$d/$project.glb" "$project-2"
  for f in "$d/$project.glb" "$d/$project-2.glb"; do
    hasnt "$f" extras; hasnt "$f" extensions; hasnt "$f" emissive
  done
  [ "$(version "$d/$project-2.omscene")" != OMSCN016 ] || fail "a shiny object of $project turned into metal"
done

# --- the borders: 0.5 and up is metal, glass or a lamp ---
# with SED: the six balls with one thing changed
with() { sed "$1" "$six" > "$d/changed.gltf"; if cmp -s "$six" "$d/changed.gltf"; then fail "nothing changed: $1"; fi; }
with 's/"metallicFactor": 0.4,/"metallicFactor": 0.5,/; s/"roughnessFactor": 0.5$/"roughnessFactor": 0.42/'; trip "$d/changed.gltf" edge; has "$d/edge.glb" '"name":"Plastic","pbrMetallicRoughness":{"baseColorFactor":[0.9,0.1,0.1,1],"metallicFactor":1,"roughnessFactor":0.42},"extras":{"finish":"metal"'
with 's/"transmissionFactor": 1$/"transmissionFactor": 0.49/'; trip "$d/changed.gltf" edge; hasnt "$d/edge.glb" '"finish":"glass"'
with 's/"emissiveStrength": 12.5/"emissiveStrength": 0.49/'; trip "$d/changed.gltf" edge; hasnt "$d/edge.glb" '"finish":"glow"'
with 's/"emissiveStrength": 12.5/"emissiveStrength": 1e7/'; trip "$d/changed.gltf" edge; has "$d/edge.glb" '"emissiveFactor":[1,0.6,0.25],"extensions":{"KHR_materials_emissive_strength":{"emissiveStrength":1e6}'
grep -qF "stronger than 1000000" "$d/said" || fail "it does not say that a lamp was too strong"

# --- numbers out of range: refused by name, and no file ---
refused=0
no() {
  with "$1"; got=0
  "$model" open "$d/changed.gltf" "$d/no.omscene" > /dev/null 2> "$d/why" || got=$?
  [ "$got" = 54 ] || fail "expected 54, got $got: $1"
  grep -qF "outside its range: $2" "$d/why" || fail "it does not name $2: $(cat "$d/why")"
  [ ! -e "$d/no.omscene" ] || fail "a refusal left a file: $1"
  refused=$((refused + 1))
}
no 's/"metallicFactor": 0.4,/"metallicFactor": 1.4,/' metallicFactor
no 's/"metallicFactor": 0.4,/"metallicFactor": -0.4,/' metallicFactor
no 's/"roughnessFactor": 0.14/"roughnessFactor": 14/' roughnessFactor
no 's/"transmissionFactor": 1$/"transmissionFactor": 1.01/' transmissionFactor
no 's/"emissiveStrength": 12.5/"emissiveStrength": -1/' emissiveStrength
no 's/^    0.25$/    2.5/' emissiveFactor
no 's/"ior": 1.7/"ior": 0.7/' ior
no 's/"attenuationDistance": 0.5/"attenuationDistance": 0/' attenuationDistance
ours() { no "s/made by hand for this test/Bowerbird/; s/\"name\": \"Lamp\",\$/\"name\": \"Lamp\", \"extras\": {$1},/$3" "$2"; }
ours '"finish": "wood"' finish ''
ours '"finish": "glow", "shine": 1.5' shine ''
ours '"finish": "glow"' emissiveStrength '; s/"emissiveStrength": 12.5/"emissiveStrength": 1000001/'

# --- in the realistic look: paint keeps its colors, and the lamp is white ---
"$still" "$repo/assets" "$d/one.omscene" - 240 100 0 1 1 360 60 light=real samples=8 > "$d/six.rgb"
od -An -v -tu1 -w3 "$d/six.rgb" | awk '
  $1 > 90 && $3 < $1 / 3 && NR % 240 > 160 { red++ }  $3 > 70 && $1 < $3 / 3 { blue++ }  $1 > 250 && $2 > 250 && $3 > 240 { white++ }
  END { printf "%d red, %d blue, %d white\n", red, blue, white; exit !(red > 150 && blue > 60 && white > 150) }' > "$d/seen" || fail "colors in the realistic look: $(cat "$d/seen")"
echo "PASS glTF materials: metal, glass and lamps opened, saved and opened again, plain models without them, $refused numbers refused, $(cat "$d/seen") pixels"
