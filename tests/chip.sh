#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# The realistic look on the graphics chip of an NVIDIA GB10: the picture of the processor, the same bytes every time, less noise with more samples,
# and a plain sentence whenever the processor has to do the work. Without such a chip only the last part runs.
# usage: chip.sh PROGRAMS_FOLDER REPOSITORY
set -eu
still="$1/bowerbird-still"; repo=$2
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-chip.XXXXXX")"
trap 'rm -rf "$d"' EXIT INT TERM
fail() { echo "FAIL graphics chip: $1" >&2; exit 1; }
draw() { p=$1; shift; "$still" "$repo/assets" "$p" - "$@"; }
numbers() { od -An -v -tu1 -w3 "$1"; }
# apart A B: mean difference of two pictures in thousandths of a step, how many of 10000 pixels differ by more than 3 steps of 255,
# and how much brighter or darker the first is on the whole, in thousandths of a step
apart() {
  numbers "$1" > "$d/a"; numbers "$2" > "$d/b"
  paste "$d/a" "$d/b" | awk '{ m = 0; for (k = 1; k < 4; k++) { x = $k - $(k + 3); g += x; if (x < 0) x = -x; s += x; if (x > m) m = x } if (m > 3) n++ } END { if (g < 0) g = -g; printf "%d %d %d", 1000 * s / (3 * NR), 10000 * n / NR, 1000 * g / (3 * NR) }'
}
# like NAME A B: at most 20 thousandths of a step on average, 10 of 10000 pixels, and 10 thousandths brighter or darker on the whole
LIKE="20 10 10"
like() {
  # shellcheck disable=SC2046
  set -- "$1" $(apart "$2" "$3")
  echo "  $1: $2 thousandths of a step apart, $3 of 10000 pixels by more than 3 steps, $4 brighter or darker" >> "$d/numbers"
  # shellcheck disable=SC2086
  set -- "$@" $LIKE
  [ "$2" -le "$5" ] && [ "$3" -le "$6" ] && [ "$4" -le "$7" ] || fail "$1 is not the picture of the processor: $2 thousandths of a step apart, $3 of 10000 pixels by more than 3, $4 brighter or darker"
}

kinds="11 kinds of pictures"
glass="$repo/examples/Glass.omscene"
if ! "$still" chip; then
  # No chip: on=chip says so and gives the processor's picture. Without a word nothing is said.
  draw "$glass" 96 64 light=real samples=4 on=processor > "$d/cpu"
  draw "$glass" 96 64 light=real samples=4 on=chip > "$d/chip" 2> "$d/said"
  cmp -s "$d/cpu" "$d/chip" || fail "without a chip the picture is not the processor's"
  grep -q "no graphics chip" "$d/said" || fail "it does not say that there is no chip"
  draw "$glass" 96 64 light=real samples=4 > "$d/chip" 2> "$d/said"
  cmp -s "$d/cpu" "$d/chip" && [ ! -s "$d/said" ] || fail "without a chip and without a word it should be quiet"
  echo "PASS realistic look without a graphics chip: the processor draws it and says so. NOT_RUN on this computer: pictures on the chip"
  exit 0
fi

# pair NAME PROJECT WORDS...: both ways, and nothing is said
pair() {
  name=$1; p=$2; shift 2
  draw "$p" "$@" on=chip > "$d/$name.chip" 2> "$d/said" || fail "$name was not drawn on the chip"
  [ ! -s "$d/said" ] || fail "$name: $(cat "$d/said")"
  draw "$p" "$@" on=processor > "$d/$name.cpu"
  [ -s "$d/$name.chip" ] || fail "$name is empty"
  like "$name" "$d/$name.chip" "$d/$name.cpu"
}
real="light=real samples=16"
# shellcheck disable=SC2086
{
pair glass "$glass" 240 136 $real
pair night "$repo/examples/Flight.omscene" 240 136 $real
pair sea "$repo/examples/Sunset.omscene" 240 136 $real
pair soft-focus "$repo/examples/Neon.omscene" 240 136 $real aperture=40 focus=80
pair unfiltered "$repo/examples/Rigged.omscene" 240 136 $real filter=off
pair no-floor "$glass" 160 96 $real floor=off
pair odd-size "$repo/examples/Shapes.omscene" 101 67 $real sky=40 bright=150
# Too large for one launch: several bands of rows, and more than the 32 samples of one launch.
pair many-launches "$glass" 480 280 light=real samples=40
}
# Six kinds of light and material, then a film: things and the camera move while the shutter is open.
film() { draw "$repo/examples/Rigged.omscene" 160 96 "$1" "$2" 4 400 100 light=real samples=16 aperture=20 blur=90 "$3"; }
film 0 1 on=chip > "$d/film.chip"; film 0 1 on=processor > "$d/film.cpu"
like moving "$d/film.chip" "$d/film.cpu"
film 1 2 on=chip > "$d/odd"; film 0 2 on=chip > "$d/even"
s=46080
{ head -c $s "$d/even"; head -c $s "$d/odd"; tail -c $s "$d/even"; tail -c $s "$d/odd"; } | cmp -s - "$d/film.chip" || fail "one program and two programs do not agree on a film"

# Written scenes: metal and lamps at night, the smallest scene there is, and one with many things.
scene="$1/bowerbird-scene"
if [ -x "$scene" ]; then
  write() { printf "$2" > "$d/$1.txt"; "$scene" build "$d/$1.omscene" "$d/$1.txt" > /dev/null || fail "$1 was not built"; }
  write lamps 'time night\nground wood\nglobe\nlamp at=0.5,0.4\ncandle at=-0.6,0.5\nball at=0,0.9 size=0.4 made=metal colour=gold\nball at=1.2,0.2 size=0.4 made=glass\n'
  write one 'ball\n'
  { printf 'time day\nground grass\n'; for x in -4 -3 -2 -1 0 1 2 3 4; do for z in -4 -3 -2 -1 0 1; do echo "tree at=$x,$z size=0.6"; done; done; } > "$d/wood.txt"
  "$scene" build "$d/wood.omscene" "$d/wood.txt" > /dev/null || fail "the wood was not built"
  # shellcheck disable=SC2086
  for name in lamps one wood; do pair $name "$d/$name.omscene" 160 96 $real; done

  # Water with rain and wakes, every surface pattern on things and on the ground, mist and light in the air.
  write rain 'time day\nground water\nwater calm\nboat name=b at=0,0\nrain heavy\n'
  write wake 'time sunset\nground water\nwater waves\nboat name=b\nkey b 0 at=-1.5,0\nkey b 120 at=1,0\n'
  write pond 'time day\nground grass\npond at=0,0 surface=water\nrain light\n'
  write skins 'time day\nground stone surface=wood\nbox at=-1.6,0 colour=red surface=brick\nbox at=-0.9,0.5 size=0.6 surface=plaster\nball at=-0.2,0 size=0.7 surface=paper\nbox at=0.5,0 size=0.6 surface=stone\nball at=1,0.6 size=0.6 surface=cloth\nbox at=1.6,0 size=0.6 surface=bark\nball at=-0.6,1.2 size=0.5 surface=soil\nbox at=0.2,1.2 size=0.5 surface=brushed\nball at=0.9,1.4 size=0.5 surface=snow\n'
  write snow 'time sunset\nground earth surface=snow\nball at=0,0 size=0.5 surface=brick\nball at=1,0 size=0.5 surface=wood\n'
  write mist 'time day\nground grass\nhouse at=0,-1\ntree at=1.5,-2\nmist both\n'
  write beams 'time night\nground earth\nlamp at=0,0\nlamp at=-1,-1\ntree at=1,0\nbeams strong\nmist low\n'
  # Glass with light in the air, a street with many lamps, and 24 trees in one place, where a ray has to remember more than 16 places.
  write haze 'time sunset\nground stone\nbox at=-0.8,0 surface=brick\nball at=0,0.8 size=0.4 made=glass\nmist low\n'
  { printf 'time night\nground stone\nhouse at=0,-3\nball at=0.4,1 made=metal\n'; for x in -3 -2 -1 0 1 2 3; do for z in -2 0 1.5; do echo "lamp at=$x,$z"; done; done; } > "$d/street.txt"
  { printf 'time day\nground stone\n'; for k in $(seq 1 24); do echo "tree at=0.0$((k % 5)),0.0$((k % 7)) size=1.$((k % 9))"; done; } > "$d/heap.txt"
  for name in street heap; do "$scene" build "$d/$name.omscene" "$d/$name.txt" > /dev/null || fail "$name was not built"; done
  # shellcheck disable=SC2086
  {
    LIKE="60 20 20"
    pair rain "$d/rain.omscene" 160 96 $real
    LIKE="20 10 10"
    for name in pond skins snow mist beams haze street heap; do pair $name "$d/$name.omscene" 160 96 $real; done
    pair wake "$d/wake.omscene" 160 96 60 1000 61 380 100 $real
  }
  # Grass and the sunny room. A ray that passes a blade or the edge of the sun by less than a rounding error meets it on one side and not on the
  # other, and the rest of that path is another one. About one path in a hundred does. Such pictures may differ a little more, but in no direction.
  # The filter leaves thin lines alone and these dots with them, so there are four times as many samples here, and the dots get fewer.
  LIKE="300 200 60"
  write meadow 'time day\nground grass\nball at=0,-2 size=0.3\ngrass meadow\nwind strong\n'
  write dry 'time sunset\nground earth\nball at=0,-2 size=0.3\ngrass dry\nlamp at=0.5,0.5\n'
  write room 'time day\nroom sunlit\nchair at=0,-1\nball at=1,0 made=glass\nbox at=-1,0 surface=cloth\n'
  write dusk 'time sunset\nroom sunlit\nbeams strong\ntable at=0,-1\nlamp at=-1.5,-1\n'
  write dark 'time night\nroom sunlit\nchair at=0,-1\nlamp at=1,-1\n'
  write all 'time sunset\nground grass\ngrass short\nwind light\npond at=0.8,0.3 surface=water\nrain light\nmist low\nbeams soft\nbox at=-0.8,0 surface=brick\nball at=0,0.8 size=0.4 made=glass\n'
  # shellcheck disable=SC2086
  for name in meadow dry room dusk dark all; do pair $name "$d/$name.omscene" 160 96 light=real samples=64; done
  LIKE="20 10 10"
  draw "$d/all.omscene" 160 96 light=real samples=64 > "$d/again"
  cmp -s "$d/again" "$d/all.chip" || fail "the same command gave other bytes with grass, water and mist"
  kinds="29 kinds of pictures"
fi

# The same command gives the same bytes, and without a word the chip is used.
draw "$glass" 240 136 light=real samples=16 > "$d/again"
cmp -s "$d/again" "$d/glass.chip" || fail "the same command gave other bytes"

# Twice as good with four times the samples, on both, against 4096 samples from the processor.
draw "$glass" 64 64 light=real samples=4096 filter=off on=processor > "$d/true"
wrong() { draw "$glass" 64 64 light=real samples="$1" filter=off on="$2" > "$d/try"; apart "$d/try" "$d/true" | cut -d' ' -f1; }
last=1000000
for n in 4 16 64 256; do
  c=$(wrong $n chip); p=$(wrong $n processor)
  echo "  $n samples: $c thousandths of a step from the truth on the chip, $p on the processor" >> "$d/numbers"
  [ $((c * 100)) -lt $((last * 75)) ] || fail "more samples do not help: $c after $last"
  [ $((c * 100)) -le $((p * 105)) ] && [ $((p * 100)) -le $((c * 105)) ] || fail "$n samples: $c on the chip, $p on the processor"
  last=$c
done

# When the chip cannot be used the processor draws the very same picture as with on=processor, and says so.
if command -v bwrap >/dev/null 2>&1 && bwrap --dev-bind / / --dev /dev true 2>/dev/null; then
  hidden() { bwrap --dev-bind / / --dev /dev "$still" "$repo/assets" "$glass" - 240 136 light=real samples=16 "$@"; }
  hidden on=chip > "$d/try" 2> "$d/said"
  cmp -s "$d/try" "$d/glass.cpu" || fail "without the chip the picture is not the processor's"
  grep -q "no graphics chip" "$d/said" || fail "it does not say that there is no chip"
  hidden > "$d/try" 2> "$d/said"
  cmp -s "$d/try" "$d/glass.cpu" && [ ! -s "$d/said" ] || fail "without the chip and without a word it should be quiet"
  gone="hidden chip"
else
  gone="NOT_RUN hidden chip"
fi
# A film: its record says where it was drawn, and making it again goes to the same place.
films="NOT_RUN films"
if [ -x "$1/bowerbird" ] && command -v ffmpeg >/dev/null 2>&1; then
  mkdir "$d/programs"; cp "$1/bowerbird" "$still" "$1/bowerbird-film" "$d/programs/"; ln -s "$repo/assets" "$d/assets"
  bird="$d/programs/bowerbird"
  # shellcheck disable=SC2086
  shot() { "$bird" shot "$glass" "$d/$1.mp4" 160x128 seconds=0.5 turn=20 light=real samples=4 $2 > "$d/said" 2>&1 || fail "the film $1 was not made: $(cat "$d/said")"; [ ! -s "$d/said" ] || fail "film $1: $(cat "$d/said")"; }
  shot free ""; shot chip on=chip; shot cpu on=processor
  cmp -s "$d/free.mp4" "$d/chip.mp4" || fail "without a word the film is not drawn on the chip"
  [ "$(grep -c '^word on=chip$' "$d/free.mp4.record")" = 1 ] && [ "$(grep -c '^word on=chip$' "$d/chip.mp4.record")" = 1 ] || fail "the record does not say on=chip once"
  grep -q '^drawn on the graphics chip$' "$d/free.mp4.record" && grep -q '^drawn on the processor$' "$d/cpu.mp4.record" || fail "the record does not say where the film was drawn"
  for film in free cpu; do
    "$bird" check "$d/$film.mp4" again "$repo/examples" > "$d/said" 2>&1 || fail "made again, $film is different: $(cat "$d/said")"
    grep -q "byte for byte" "$d/said" || fail "made again, $film has other bytes: $(cat "$d/said")"
  done
  films="films made again to the byte"
fi
refuse() { got=0; draw "$glass" 96 64 "$@" > "$d/out" 2>/dev/null || got=$?; [ "$got" = 2 ] && [ ! -s "$d/out" ] || fail "not refused: $*"; }
refuse light=real on=
refuse light=real on=moon
refuse on=chip
[ -z "${CHIP_NUMBERS:-}" ] || cp "$d/numbers" "$CHIP_NUMBERS"
cat "$d/numbers"
echo "PASS realistic look on the graphics chip: $kinds like the processor's, the same bytes every time, noise falls alike, $films, $gone, 3 refusals"
