#!/bin/sh
# SPDX-License-Identifier: MIT
# Build the bowerbird command and the picture, listening and speaking programs beside it.
# usage: programs.sh TARGET OUT_DIR   (a64linux, x86linux or a64macos)
set -eu

target=$1
out=$2
here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OMC="${OMC:-$HOME/.local/bin/omc}"
S="$here/src"
V="$here/voice"
K="$here/support"
PHASE="$K/src/algebra/phase_twin.om"
work="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-programs.XXXXXX")"
trap 'rm -rf "$work"' EXIT INT TERM
mkdir -p "$out"

arch=a64
if [ "$target" = x86linux ]; then arch=x86; fi

# build NAME: compile the units on standard input
build() {
  { printf 'target %s\nom2\n' "$target"; grep -v '^om2$'; } > "$work/$1.om"
  "$OMC" ${CHIP:-} --out "$work/$1" < "$work/$1.om"
  chmod 755 "$work/$1"
  if [ "$target" = a64macos ] && command -v codesign >/dev/null 2>&1; then
    codesign -s - -f "$work/$1"
  fi
  mv "$work/$1" "$out/$1"
  printf 'built %s for %s, %s bytes\n' "$1" "$target" "$(wc -c < "$out/$1" | tr -d ' ')"
}

paint_units() {
  cat "$S/hot_bufs.om" "$S/png.om" "$S/safetensors.om" "$S/vae_math.om" "$S/lora.om" \
    "$S/lora_extract.om" "$S/bpe.om" "$S/clip.om" "$S/clip_simd_$arch.om" "$S/unet.om" \
    "$S/unet_simd_$arch.om" "$S/vae.om" "$S/vae_simd_$arch.om" "$S/sampler.om" "$S/worker.om"
}

# macOS has no Linux shared-memory words, so the Mac build takes them from mac/shared_memory.om.
paint_for_mac() {
  cat "$here/mac/shared_memory.om"
  paint_units | sed -E \
    -e 's/(^|[^A-Za-z0-9_])map(read|write) (.*) ([A-Za-z0-9_]+) 0 (.+)$/\1hostmap\2 \3 ulong libptr \4 0 \5 \5/' \
    -e 's/(^|[^A-Za-z0-9_])map(new|drop|get|set)([^A-Za-z0-9_]|$)/\1hostmap\2\3/g' \
    -e 's/^([A-Za-z0-9_]+) = cpu[sg]et .*/\1 = long 0/'
}

voice_units() {
  cat "$V/$1-data.om"
  sed -n '/^const PT_PI /,/^fn pt_atan_pos /{ /^fn pt_atan_pos /!p; }' "$PHASE"
  cat "$V/angle.om"
  sed -n '/^fn pt_atan2 /,/^fn pt_pow10 /{ /^fn pt_pow10 /!p; }' "$PHASE"
  cat "$V/host.om" "$V/$1-core.om" "$V/$1.om"
}

cores=linux
if [ "$target" = a64macos ]; then cores=mac; fi
cat "$here/../tools/bowerbird.om" "$here/../tools/camera_path.om" "$here/../tools/camera_jobs.om" "$here/../tools/look_words.om" "$here/../tools/film_jobs.om" "$here/../tools/scene_jobs.om" "$here/../tools/model_jobs.om" "$here/../tools/film_fades.om" "$here/../tools/film_write.om" "$here/../tools/sound_mix.om" "$here/../tools/music_jobs.om" \
  "$here/support/gpu/tile/sha256_dyn.om" "$here/../tools/sum.om" "$here/../tools/film_record.om" "$here/../tools/film_check.om" "$here/../tools/cores_$cores.om" | build bowerbird
voice_units listen | build bowerbird-listen
voice_units speak | build bowerbird-speak
if [ "$target" = a64macos ]; then
  paint_for_mac | build bowerbird-paint
else
  paint_units | build bowerbird-paint
fi
if [ "$target" = a64linux ]; then
  T="$K/gpu/tile"
  B="$K/gpu/nvidia/native/blackwell"
  G="$here/gpu"
  cat "$T/sha256_dyn.om" "$T/sm121_addresses.om" "$K/gpu/nvidia/native/nvrm/context.om" \
    "$B/vector.om" "$B/launch.om" "$B/batch.om" "$K/om/encoder/bw_enc_sm121.om" \
    "$S/safetensors.om" "$S/vae_math.om" "$G/emit_diff_sm121.om" "$G/runtime_gb10.om" \
    "$S/lora.om" "$S/lora_extract.om" "$S/bpe.om" "$S/png.om" "$G/lora_gb10.om" "$G/vae_gb10.om" \
    "$G/clip_gb10.om" "$G/adapter_gb10.om" "$G/unet_gb10.om" "$S/sampler.om" "$S/worker.om" |
    build bowerbird-paint-gb10
fi
