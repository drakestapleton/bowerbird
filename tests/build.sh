#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# bowerbird build: a scene text becomes a project. Refusals name the line and leave no file behind.
# usage: build.sh PROGRAMS_FOLDER
set -eu
bird=$1/bowerbird
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-build.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
cd "$d"
fail() { echo "FAIL bowerbird build: $*"; exit 1; }
count=0
# refuse TEXT WORDS: exit 50, a sentence with these words, and nothing new in the folder
refuse() {
  printf "$1" > text.txt
  got=0; "$bird" build no.omscene text.txt > said.txt 2>&1 || got=$?
  [ "$got" = 50 ] || fail "expected 50, got $got: $1"
  grep -qF -- "$2" said.txt || fail "expected '$2', got: $(cat said.txt)"
  [ ! -e no.omscene ] && [ ! -e no.scene.txt ] || fail "a refusal left a file: $1"
  count=$((count + 1))
}
refuse 'cat\nzorp\n' 'line 2: I do not know the word "zorp"'
refuse 'cat on=table\n' 'line 1: There is no thing named "table"'
refuse 'cat\n\ntable on=table\n' 'line 3: A thing cannot stand on'
refuse 'cat on=dog\ndog on=cat\n' 'line 1: This thing and another one wait for each other'
refuse 'tree colour=blurple\n' 'line 1: "blurple" is not a colour'
refuse 'tree size=0\n' 'line 1: "size=0" is outside'
refuse 'tree size=9999999999\n' 'line 1: "size=9999999999" is outside'
refuse 'tree count=0\n' 'line 1: "count=0" is outside'
refuse 'tree count=99999999999\n' 'line 1: "count=99999999999" is outside'
refuse 'cat jumps=4\n' 'line 1: "jumps" is not understood'
refuse 'table\ncat on=table under=table\n' 'line 2: "under" is a second place'
refuse 'cat\nkey cat 200 at=1,1\n' 'line 2: "200" is outside'
refuse 'cat\nkey cat x at=1,1\n' 'line 2: A key line is'
refuse 'time noon\ncat\n' 'line 1: "noon" needs a value from this list: day'
refuse 'cat do=explode\n' 'line 1: "explode" needs a value from this list: still'
refuse 'ball made=wood\n' 'line 1: "wood" needs a value from this list: plain, metal, glass, glow.'
refuse 'ball made\n' 'line 1: "made" is not understood'
refuse 'lamp glow=10001\n' 'line 1: "glow=10001" is outside'
refuse 'lamp glow=-1\n' 'line 1: "glow=-1" is outside'
refuse 'cat\nball made=glass glow=2\n' 'line 2: This thing gives no light. Write made=glow'
refuse 'cat at=1\n' 'line 1: "at" needs numbers'
refuse 'cat name=x\ndog name=x\n' 'line 2: "x" is already the name'
refuse 'cat facing=nobody\n' 'line 1: "nobody" is not in this scene'
refuse 'ball mood=sad\n' 'line 1: "mood" works only for characters with a face that can change: cat, dog,'
refuse 'pip\nkey pip 10 mood=hungry\n' 'line 2: "hungry" needs a value from this list: calm'
refuse 'pip look=moonbase\n' 'line 1: There is no thing named "moonbase"'
refuse 'cat\ncamera zoom=0\n' 'line 2: "zoom=0" is outside'
refuse '\001\002\n' 'line 1: The scene text holds signs'
refuse '# nothing here\n' 'There is nothing in this scene yet'
refuse 'cat name=../../etc/passwd\n' 'is not a good name'
# want CODE WORDS...: only the exit code
want() {
  code=$1; shift; got=0
  "$bird" "$@" > said.txt 2>&1 || got=$?
  [ "$got" = "$code" ] || fail "expected $code, got $got: $* ($(cat said.txt))"
  count=$((count + 1))
}
printf 'table\ncat on=table\n' > good.txt
want 2 build
want 2 build new.omscene
want 2 build new.scene good.txt
want 2 build new.omscene none.txt
want 3 build no-folder/new.omscene good.txt
[ "$(ls | tr '\n' ' ')" = "good.txt said.txt text.txt " ] || fail "a refusal left a file: $(ls)"
want 0 build new.omscene good.txt
cmp good.txt new.scene.txt || fail "the scene text beside the project is not the one that was given"
cp new.omscene copy; want 3 build new.omscene good.txt; cmp copy new.omscene || fail "an old project was changed"
rm new.omscene; want 3 build new.omscene good.txt; cmp good.txt new.scene.txt || fail "an old scene text was changed"
[ ! -e new.omscene ] || fail "a project was written next to an old scene text"
want 0 build new.omscene new.scene.txt
cmp copy new.omscene || fail "the same text gave another project"
want 0 build again.omscene new.scene.txt
cmp copy again.omscene || fail "the same text gave another project under another name"
want 0 things
grep -q '^  cat: ' said.txt || fail "the list of things has no cat"
# A count is limited by memory only: a large one is built, or refused in one sentence.
printf 'flower count=400\n' > many.txt
want 0 build many.omscene many.txt
refuse 'flower count=100000\n' 'line 1: The scene is too large for the memory'
if "$1/bowerbird-still" "$2/assets" new.omscene - 64 64 > a.ppm 2>/dev/null; then
  [ "$(wc -c < a.ppm | tr -d ' ')" = 12301 ] || fail "the picture of a built scene has the wrong size"
else fail "a built scene cannot be drawn"; fi
echo "PASS bowerbird build: $count refusals and builds, each refusal names its line and leaves no file"
