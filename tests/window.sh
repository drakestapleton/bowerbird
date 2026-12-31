#!/bin/sh
# SPDX-License-Identifier: MIT
# sh tests/window.sh [A B C D]    drive the built Linux app in four virtual screens at once, about two minutes
# KEEP=folder keeps the pictures it takes. Needs Xvfb and ffmpeg.
set -eu
here="$(cd "$(dirname "$0")/.." && pwd)"
app="$here/build/Bowerbird/Bowerbird"
[ -x "$app" ] || { echo "build the app first: sh build.sh --app" >&2; exit 1; }
work="$(mktemp -d)"; servers=""
finish() { for s in $servers; do kill "$s" 2>/dev/null || :; done; if [ -n "${KEEP:-}" ]; then mkdir -p "$KEEP"; cp -R "$work/." "$KEEP/"; fi; rm -rf "$work"; }
trap finish EXIT
trap 'exit 1' INT TERM
ffmpeg -v error -nostdin -f lavfi -i testsrc2=s=1280x720:r=30:d=22 -f lavfi -i sine=f=440:r=44100:d=22 \
  -c:v libx264 -preset veryfast -pix_fmt yuv420p -c:a aac "$work/clip.mp4"
ffmpeg -v error -nostdin -f lavfi -i testsrc2=s=1400x700:d=1 -frames:v 1 "$work/banner.png"
[ $# -gt 0 ] || set -- A B C D
screen=60; jobs=""
for part in "$@"; do
  home="$work/$part"; mkdir -p "$home/bowerbird-out" "$home/.config/bowerbird"; echo http://127.0.0.1:1 > "$home/.config/bowerbird/writer"; cp "$work/clip.mp4" "$work/banner.png" "$home/bowerbird-out/"
  while [ -e "/tmp/.X11-unix/X$screen" ] || [ -e "/tmp/.X$screen-lock" ]; do screen=$((screen + 1)); done
  Xvfb ":$screen" -screen 0 1400x900x24 >/dev/null 2>&1 & servers="$servers $!"
  tries=0; while [ ! -e "/tmp/.X11-unix/X$screen" ] && [ $tries -lt 50 ]; do sleep 0.1; tries=$((tries + 1)); done
  env HOME="$home" DISPLAY=":$screen" BOWERBIRD_CHECK=1 BOWERBIRD_CHECK_PANELS=1 "BOWERBIRD_CHECK_$part=1" "$app" </dev/null >"$work/$part.txt" 2>&1 & jobs="$jobs $!:$part"
done
bad=0
for job in $jobs; do
  code=0; wait "${job%%:*}" || code=$?
  cat "$work/${job##*:}.txt"; [ $code = 0 ] || { echo "part ${job##*:} stopped with $code"; bad=1; }
done
[ $bad = 0 ] && echo "PASS window: $# parts" || exit 1
