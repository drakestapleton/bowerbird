#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Shows that tests/why.sh can fail. Breaks one thing at a time in a copy.
# usage: sh tests/break_why.sh
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-break.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
bad=0
count=0
# broken NAME WORDS FILE OLD NEW: the test has to stop with these words
broken() {
  count=$((count + 1))
  rm -rf "$work/copy"; mkdir "$work/copy"
  cp -R "$repo/src" "$repo/tools" "$repo/tests" "$repo/build.sh" "$work/copy/"
  for name in engine assets examples docs; do ln -s "$repo/$name" "$work/copy/$name"; done
  f="$work/copy/$3"
  [ "$(grep -cF -- "$4" "$f")" = 1 ] || { echo "FAIL $1: the line to break is not there once"; bad=1; return 0; }
  OLD="$4" NEW="$5" awk '{ i = index($0, ENVIRON["OLD"]); if (i) $0 = substr($0, 1, i - 1) ENVIRON["NEW"] substr($0, i + length(ENVIRON["OLD"])); print }' "$f" > "$f.new"
  mv "$f.new" "$f"
  got=0; TMPDIR="$work" sh "$work/copy/build.sh" --why > "$work/log" 2>&1 || got=$?
  if [ "$got" = 1 ] && grep -q "^FAIL why: .*$2" "$work/log"; then echo "caught $1"; else echo "FAIL $1: exit $got, $(tail -1 "$work/log")"; bad=1; fi
}
broken part-not-marked "its points" src/studio_project.om "why_at WHY_POINTS" "why_at WHY_PLACE"
broken object-one-off "Object 1 of 8" src/project_marks.om "  put why_mark 0 add i 1" "  put why_mark 0 i"
broken name-forgotten "Porcelain" src/studio_project.om "why_named size" "why_named 0"
broken wrong-one-of-a-pair "9 at byte" src/project_why.om "    first = not valid_finish a 0.0f64" "    first = false"
broken short-file-not-seen "ends too early, in object 4" src/project_why.om "    early = gt get project_cursor 0 n" "    early = false"
broken reading-beyond-the-end "goes on after it" src/project_why.om "  if and eq what WHY_END lt p n" "  if and eq what WHY_END lt p 0"
broken photo-is-a-text "called a text" src/project_why.om "        plain = false" "        plain = true"
[ $bad = 0 ] && echo "PASS each of the $count broken versions was caught" || exit 1
