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
# The processor draws here. tests/chip.sh compares the graphics chip with it.
real() {
  case " $* " in *" light=real "*) set -- "$@" on=processor ;; esac
  "$still" "$repo/assets" "$@"
}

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
  taskset -c "$cpu" "$still" "$repo/assets" "$glass" - 96 64 light=real samples=8 blur=0 on=processor | cmp -s - "$d/many.ppm" || fail "one processor and many do not agree"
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

# Every new word changes the picture, and 100 is what one gets without it.
for word in sky=40 bright=150; do
  if real "$glass" - 96 64 light=real samples=8 "$word" | cmp -s - "$d/base.ppm"; then fail "$word changes nothing"; fi
done
real "$glass" - 96 64 light=real samples=8 sky=100 bright=100 | cmp -s - "$d/base.ppm" || fail "sky=100 bright=100 is not the usual light"

# Without the round stage the bright floor in front is gone.
# lower FILE: how bright the lower quarter of the picture is on average
lower() { tail -c 4608 "$1" | od -An -v -tu1 -w3 | awk '{ n += $1 + $2 + $3 } END { printf "%d", n / NR }'; }
real "$glass" - 96 64 light=real samples=8 floor=off > "$d/free.ppm"
with=$(lower "$d/base.ppm"); without=$(lower "$d/free.ppm")
[ "$without" -lt $((with - 60)) ] || fail "floor=off leaves the floor: $with with it, $without without"

# Written scenes. colours FILE: the mean red, green and blue of the lower quarter of a 96 by 64 picture.
colours() { tail -c 4608 "$1" | od -An -v -tu1 -w3 | awk '{ r += $1; g += $2; b += $3 } END { printf "%d %d %d\n", r / NR, g / NR, b / NR }'; }
scene="$(dirname "$still")/bowerbird-scene"
if [ -x "$scene" ]; then
  written() { # NAME TEXT WORDS...
    name=$1; printf "$2" > "$d/$name.txt"; shift 2
    "$scene" build "$d/$name.omscene" "$d/$name.txt" > /dev/null || fail "$name was not built"
    real "$d/$name.omscene" - 96 64 light=real samples=16 "$@" > "$d/$name.ppm"
    colours "$d/$name.ppm"
  }
  # The walls of a house have flat sides, as the rocks of the coast do. They do not bring the sea with them.
  set -- $(written meadow 'time day\nground grass\nhouse at=0,-1\n')
  [ "$2" -gt "$1" ] && [ "$2" -gt "$3" ] || fail "grass by day is not green: $*"
  real "$d/meadow.omscene" - 96 64 light=real samples=16 floor=off | cmp -s - "$d/meadow.ppm" || fail "floor=off changes the ground of a written scene"
  set -- $(written boards 'time night\nground wood\nhouse at=0,-1\n' bright=400)
  [ "$1" -gt $(($3 + 10)) ] || fail "wood at night is not brown: $*"
  set -- $(written sea 'time day\nground water\nhouse at=0,-1\n')
  [ "$3" -gt "$1" ] || fail "water by day is not blue: $*"
  # An evening is gold near the horizon and violet high up, and far hills stand between the ground and the sky.
  written dusk 'time sunset\nground grass\nball at=0,-1 size=0.3\n' > /dev/null
  band() { od -An -v -tu1 -w3 -j $((13 + $2 * 288)) -N 576 "$1" | awk '{ r += $1; g += $2; b += $3 } END { printf "%d %d %d\n", r / NR, g / NR, b / NR }'; }
  set -- $(band "$d/dusk.ppm" 0)
  [ "$3" -gt "$2" ] || fail "the evening sky is not violet high up: $*"
  gold=0; for row in 6 8 10 12 14; do set -- $(band "$d/dusk.ppm" $row); if [ "$1" -gt $(($3 + 40)) ]; then gold=$((gold + 1)); fi; done
  [ "$gold" -ge 2 ] || fail "there is no gold near the horizon"
  # Behind clear glass the filter has to work as it does elsewhere. The wall of a small house, close, seen into a globe:
  # grain is how much each pixel of the wall differs from its two neighbors, in thousandths (16, 150 when unsure pixels get no more samples, and 258 without the filter).
  written globe 'time night\nground wood\nglobe\nhouse at=0.32,0.59,-0.15 size=0.34\nlamp at=0.08,0.58,0.42 size=0.4 glow=3\n' > /dev/null
  real "$d/globe.omscene" - 192 128 0 1000 121 360 100 "0 turn=-12 tilt=6 distance=0.95 look=0,-0.3,0.3 lens=40" light=real samples=3 sky=8 bright=260 > "$d/globe.rgb"
  grain=$(od -An -v -tu1 -w3 "$d/globe.rgb" | awk '{ x = (NR - 1) % 192; y = int((NR - 1) / 192); v = $1 + $2 + $3; if (y >= 29 && y < 37 && x > 92 && x < 184) { e = 2 * l - v - ll; if (e < 0) e = -e; s += e; m += l } ll = l; l = v } END { printf "%d", 1000 * s / m }')
  [ "$grain" -lt 30 ] || fail "what is behind glass is full of grain: $grain"
  # With no light from the sky, a lamp is the only light. Without it there is none.
  set -- $(written lit 'time night\nground wood\nlamp at=0,0\n' sky=0)
  [ "$1" -gt 20 ] || fail "a lamp lights nothing: $*"
  set -- $(written unlit 'time night\nground wood\nlamp at=0,0 glow=0\n' sky=0)
  [ "$1" = 0 ] || fail "there is light without a lamp: $*"

  # Blades of grass: rough where the bare ground is smooth, moved by the wind, the same from one program and from many, and not in the quick look.
  rough() { od -An -v -tu1 -w3 -j $((13 + 288 * 40)) -N $((288 * 24)) "$1" | awk '{ v = $1 + $2 + $3; if (NR % 96 != 1) { e = v - l; if (e < 0) e = -e; s += e; m += v } l = v } END { printf "%d", 1000 * s / m }'; }
  written bare 'time day\nground grass\nball at=0,-2 size=0.3\n' > /dev/null
  set -- $(written blades 'time day\nground grass\nball at=0,-2 size=0.3\ngrass meadow\nwind strong\n')
  [ "$2" -gt "$1" ] && [ "$2" -gt "$3" ] || fail "a meadow is not green: $*"
  [ "$(rough "$d/blades.ppm")" -gt $((3 * $(rough "$d/bare.ppm"))) ] || fail "a meadow has no blades: $(rough "$d/blades.ppm") and $(rough "$d/bare.ppm")"
  written calm 'time day\nground grass\nball at=0,-2 size=0.3\ngrass meadow\n' > /dev/null
  if cmp -s "$d/calm.ppm" "$d/blades.ppm"; then fail "wind moves nothing"; fi
  real "$d/blades.omscene" - 96 64 0 1 1 360 100 light=real samples=16 > "$d/one.rgb"
  tail -c 18432 "$d/blades.ppm" | cmp -s - "$d/one.rgb" || fail "one program and many programs do not agree on a meadow"
  set -- $(written straw 'time day\nground earth\nball at=0,-2 size=0.3\ngrass dry\n')
  [ "$1" -gt "$2" ] && [ "$2" -gt "$3" ] || fail "dry grass is not the color of straw: $*"
  # Water: rain makes rings, a boat that moves leaves a wake, a standing one does not, and the pond has it too.
  sea='time day\nground water\nwater calm\nboat name=b at=0,0\n'
  written pool "$sea" > /dev/null
  written drops "${sea}rain heavy\n" > /dev/null
  if cmp -s "$d/pool.ppm" "$d/drops.ppm"; then fail "rain makes no rings"; fi
  real "$d/drops.omscene" - 96 64 light=real samples=16 blur=0 > "$d/many.ppm"
  real "$d/drops.omscene" - 96 64 0 1 1 360 100 light=real samples=16 blur=0 > "$d/one.rgb"
  tail -c 18432 "$d/many.ppm" | cmp -s - "$d/one.rgb" || fail "one program and many programs do not agree on rain"
  # Both boats are at the same place at picture 60. Only the way there differs.
  written went 'time day\nground water\nwater calm\nboat name=b\nkey b 0 at=-1.5,0\nkey b 60 at=0,0\nkey b 120 at=0,0\n' > /dev/null
  written stood 'time day\nground water\nwater calm\nboat name=b\nkey b 0 at=-1.5,0\nkey b 1 at=0,0\nkey b 60 at=0,0\nkey b 120 at=0,0\n' > /dev/null
  for name in went stood; do real "$d/$name.omscene" - 96 64 62 1000 63 360 100 light=real samples=16 blur=0 > "$d/$name.rgb"; done
  [ "$(cmp -l "$d/went.rgb" "$d/stood.rgb" | wc -l)" -gt 400 ] || fail "a boat leaves no wake"
  pond='time day\nground grass\npond at=0,0'
  written puddle "$pond\nrain heavy\n" > /dev/null
  written mirror "$pond surface=water\nrain heavy\n" > /dev/null
  if cmp -s "$d/puddle.ppm" "$d/mirror.ppm"; then fail "surface=water changes nothing"; fi
  # Every surface looks different from the plain one and from every other, also on the ground, and keeps a color that was given.
  for s in none wood plaster paper stone brick cloth bark soil brushed snow; do
    written "s-$s" "time day\\nground stone\\nbox at=0,0 size=1.5 colour=red surface=$s\\n" > /dev/null
    cksum < "$d/s-$s.ppm"
  done | sort -u | wc -l | tr -d ' ' > "$d/kinds"
  [ "$(cat "$d/kinds")" = 11 ] || fail "only $(cat "$d/kinds") of 11 surfaces differ"
  set -- $(written white 'time day\nground earth surface=snow\nball at=0,-2 size=0.3\n')
  [ "$1" -gt 150 ] || fail "ground of snow is dark: $*"
  real "$d/s-brick.omscene" - 96 64 light=real samples=16 blur=0 > "$d/many.ppm"
  real "$d/s-brick.omscene" - 96 64 0 1 1 360 100 light=real samples=16 blur=0 > "$d/one.rgb"
  tail -c 18432 "$d/many.ppm" | cmp -s - "$d/one.rgb" || fail "one program and many programs do not agree on bricks"
  # Mist hides what is far and not what is near, lies low, a lamp glows in the air, and helpers bring that light along.
  written clear 'time day\nground grass\nhouse at=0,-1\n' > /dev/null
  for m in far low both; do
    written "m-$m" "time day\nground grass\nhouse at=0,-1\nmist $m\n" > /dev/null
    if cmp -s "$d/clear.ppm" "$d/m-$m.ppm"; then fail "mist $m changes nothing"; fi
  done
  written dim 'time night\nground earth\nlamp at=0,0\n' > /dev/null
  written glow 'time night\nground earth\nlamp at=0,0\nbeams strong\n' > /dev/null
  light_of() { tail -c 18432 "$1" | od -An -v -tu1 -w3 | awk '{ s += $1 + $2 + $3 } END { printf "%d", s / 1000 }'; }
  [ "$(light_of "$d/glow.ppm")" -gt "$(light_of "$d/dim.ppm")" ] || fail "a lamp has no glow in the air"
  # A room lets the sun in through its window, closes the view, and the time of day changes it.
  for t in day sunset night; do written "room-$t" "time $t\nroom sunlit\nchair at=0,-1\n" > /dev/null; done
  # A box, because furniture gets a painted wall of its own when no room is asked for.
  written noroom 'time day\nbox at=0,-1\n' > /dev/null
  written boxroom 'time day\nroom sunlit\nbox at=0,-1\n' > /dev/null
  if cmp -s "$d/noroom.ppm" "$d/boxroom.ppm"; then fail "a room changes nothing"; fi
  # By night it has less than a third of the light. Without the walls it would be two thirds.
  [ "$(light_of "$d/room-day.ppm")" -gt $((2 * $(light_of "$d/room-night.ppm"))) ] || fail "a room is not darker at night"
  for name in glow m-both room-day; do
    real "$d/$name.omscene" - 96 64 light=real samples=16 blur=0 > "$d/many.ppm"
    real "$d/$name.omscene" - 96 64 0 1 1 360 100 light=real samples=16 blur=0 > "$d/one.rgb"
    tail -c 18432 "$d/many.ppm" | cmp -s - "$d/one.rgb" || fail "one program and many programs do not agree on $name"
  done
  # The painted sky of a day has no steps. Compare the mean of each row with that of the row above it.
  written sky 'time day\nground grass\nbook at=0,0 size=0.5\ncamera height=2\n' > /dev/null
  real "$d/sky.omscene" - 96 400 light=real samples=4 > "$d/sky.ppm"
  tail -c 115200 "$d/sky.ppm" | od -An -v -tu1 -w288 | awk 'NR < 160 { s = 0; for (i = 1; i <= NF; i += 3) s += $i; s = 3 * s / NF; if (NR > 1) { e = s > p ? s - p : p - s; if (e > m) m = e } p = s } END { exit !(NR == 400 && m < 2.5) }' || fail "the sky of a day has steps"
  # Glass that stands still does not sparkle: from one picture to the next few pixels jump (252 with the old filter and three times the samples, 175 now).
  written still 'time studio\nring at=0,0 size=1.6 made=glass\n' > /dev/null
  real "$d/still.omscene" - 96 64 0 1 2 360 100 light=real samples=16 blur=0 > "$d/still.rgb"
  head -c 18432 "$d/still.rgb" | od -An -v -tu1 -w3 > "$d/still.a"
  tail -c 18432 "$d/still.rgb" | od -An -v -tu1 -w3 > "$d/still.b"
  paste "$d/still.a" "$d/still.b" | awk '{ e = $2 - $5; if (e > 12 || e < -12) n++ } END { exit !(NR == 6144 && n < 215) }' || fail "glass sparkles"
  # Behind clear glass the filter must not take the few mirrored samples for edges, or it leaves the noise in: 30 pixels jump, and 73 when it does.
  # tests/test_path.om looks at the same thing ray by ray, and finds it first.
  written clear-box 'time studio\nbox at=0,0 size=1.6 made=glass\n' > /dev/null
  real "$d/clear-box.omscene" - 96 64 0 1 2 360 100 light=real samples=16 blur=0 sky=50 > "$d/box.rgb"
  head -c 18432 "$d/box.rgb" | od -An -v -tu1 -w3 > "$d/box.a"
  tail -c 18432 "$d/box.rgb" | od -An -v -tu1 -w3 > "$d/box.b"
  jumps=$(paste "$d/box.a" "$d/box.b" | awk '{ e = $2 - $5; if (e > 12 || e < -12) n++ } END { print n + 0 }')
  [ "$jumps" -lt 50 ] || fail "clear glass is full of noise: $jumps pixels jump"
  for name in bare blades; do real "$d/$name.omscene" - 96 64 > "$d/$name.quick"; done
  cmp -s "$d/bare.quick" "$d/blades.quick" || fail "the quick look is changed by grass"
fi

# At night the quick look paints rings of light below a lamp. The realistic look must leave them out: the lamp lights the ground itself.
for sky in auto stars; do
  printf 'time night\nlight %s\nstreetlamp\nbench left=streetlamp\n' "$sky" > "$d/pool-$sky.txt"
  "$scene" build "$d/pool-$sky.omscene" "$d/pool-$sky.txt" > /dev/null || fail "pool-$sky was not built"
  real "$d/pool-$sky.omscene" - 160 90 > "$d/pool-$sky-quick.ppm"
  real "$d/pool-$sky.omscene" - 160 90 light=real samples=4 > "$d/pool-$sky.ppm"
done
if cmp -s "$d/pool-auto-quick.ppm" "$d/pool-stars-quick.ppm"; then fail "the quick look paints no light below a lamp, so this test shows nothing"; fi
cmp "$d/pool-auto.ppm" "$d/pool-stars.ppm" || fail "painted light lies on the ground of the realistic look"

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
refuse 2 light=real sky=401
refuse 2 light=real sky=
refuse 2 light=real bright=9
refuse 2 light=real floor=on
refuse 2 sky=50
refuse 2 light=real 96
refuse 2 samples=8

# A large picture needs about 330 MB. With less, the answer is 48 and no picture. Linux only: a Mac does not limit memory this way.
if [ "$(uname -s)" = Linux ]; then
  got=0
  (ulimit -v 250000; real "$glass" - 1920 1080 light=real samples=1) > "$d/out" 2>/dev/null || got=$?
  [ "$got" = 48 ] || fail "expected 48 with too little memory, got $got"
  [ ! -s "$d/out" ] || fail "a picture was written with too little memory"
fi
echo "PASS realistic look: 3 projects, the same bytes from one and from many programs, stills and film, every word works, written scenes have their own ground, sea and lamps, grass in the wind, rings and wakes on water, ten surfaces, mist and glow, a sunlit room, a smooth sky, steady glass, no stage where none is wanted, 17 refusals"
