#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OMC="${OMC:-$HOME/.local/bin/omc}"
APP_OUT="${APP_OUT:-$DIR/candidate/expanded}"
OUT_DIR="${TMPDIR:-/tmp}/omega-blender-build"
mkdir -p "$OUT_DIR"

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) target=a64macos ;;
  Linux-aarch64) target=a64linux ;;
  Linux-x86_64) target=x86linux ;;
  *) echo "unsupported host: $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac

LIB_UNITS="
  $DIR/src/bli_types.om
  $DIR/src/bli_math_base.om
  $DIR/src/bli_math_vec.om
  $DIR/src/bli_math_mat.om
  $DIR/src/bli_math_quat.om
  $DIR/src/bli_math_geom.om
  $DIR/src/bli_blend_read.om
  $DIR/src/bli_mesh.om
  $DIR/src/bli_mesh_io.om
  $DIR/src/bli_modifiers.om
  $DIR/src/bli_depsgraph.om
  $DIR/src/bli_bvh.om
  $DIR/src/bli_anim.om
  $DIR/src/bli_scene.om
  $DIR/src/bli_render.om
  $DIR/src/bli_studio_render.om
"

studio_units() {
  cat "$DIR/src/studio_scene.om" "$DIR/src/studio_example.om" "$DIR/src/studio_coast.om" \
    "$DIR/src/studio_effects.om" "$DIR/src/studio_project.om" "$DIR/src/studio_mesh.om" \
    "$DIR/src/studio_shapes.om" "$DIR/src/studio_fabric.om" "$DIR/src/studio_groups.om" \
    "$DIR/src/studio_blend.om" "$DIR/src/studio_curves.om" "$DIR/src/studio_armature.om" \
    "$DIR/src/studio_timing.om" "$DIR/src/studio_pose_import.om" "$DIR/src/studio_hierarchy.om" \
    "$DIR/src/studio_topology.om" "$DIR/src/studio_branches.om"
}

compile_video_test() {
  {
    printf 'target %s\nom2\n' "$1"
    cat "$DIR/src/video_core.om" "$DIR/tests/test_video.om"
  } | "$OMC" --out "$2"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$2"
  fi
  chmod +x "$2"
}

compile_test() {
  {
    printf 'target %s\nom2\n' "$1"
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    if [ "$2" != foundation ]; then
      studio_units
    fi
    cat "$DIR/tests/test_$2.om"
  } | "$OMC" --out "$3"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$3"
  fi
  chmod +x "$3"
}

if [ "${1:-}" = "--codegen" ]; then
  for arch in a64linux x86linux; do
    for suite in foundation studio blend; do
      compile_test "$arch" "$suite" "$OUT_DIR/$arch-$suite"
      file "$OUT_DIR/$arch-$suite"
    done
    compile_video_test "$arch" "$OUT_DIR/$arch-video"
    file "$OUT_DIR/$arch-video"
  done
  exit 0
fi

for suite in foundation studio; do
  compile_test "$target" "$suite" "$OUT_DIR/test_$suite"
  "$OUT_DIR/test_$suite"
done
compile_video_test "$target" "$OUT_DIR/test_video"
"$OUT_DIR/test_video" < "$DIR/tests/opencut_vectors.txt"

if [ -n "${BLEND_STARTUP:-}${BLEND_FIXTURES:-}" ]; then
  compile_test "$target" blend "$OUT_DIR/test_blend"
  if [ -n "${BLEND_STARTUP:-}" ]; then
    "$OUT_DIR/test_blend" < "$BLEND_STARTUP"
  fi
  if [ -n "${BLEND_FIXTURES:-}" ]; then
    for fixture in "$BLEND_FIXTURES"/*.raw; do
      test -s "$fixture"
      printf 'Fixture: %s\n' "${fixture##*/}"
      "$OUT_DIR/test_blend" < "$fixture"
    done
  fi
fi

if [ "${1:-}" = "--render" ]; then
  {
    printf 'target %s\nom2\n' "$target"
    # shellcheck disable=SC2086
    cat $LIB_UNITS "$DIR/src/main.om"
  } | "$OMC" --out "$OUT_DIR/omega-blender"
  if [ "$target" = "a64macos" ]; then
    codesign -s - -f "$OUT_DIR/omega-blender"
  fi
  chmod +x "$OUT_DIR/omega-blender"
  mkdir -p "$APP_OUT"
  "$OUT_DIR/omega-blender" > "$APP_OUT/render.ppm"
  ls -lh "$APP_OUT/render.ppm"
fi

if [ "${1:-}" = "--app" ]; then
  if [ "$target" != "a64macos" ]; then
    echo "interactive AppKit app build requires a64macos (got $target)" >&2
    exit 1
  fi
  mkdir -p "$APP_OUT/OmegaBlender.app/Contents/MacOS" "$APP_OUT/OmegaBlender.app/Contents/Resources"
  cp "$DIR/assets/"*.rgb "$DIR/assets/"*.gray "$DIR/assets/env_sky.ppm" "$DIR/assets/Rocket.icns" \
    "$DIR/assets/CREDITS.md" "$DIR/licenses/OpenCut-MIT.txt" "$APP_OUT/OmegaBlender.app/Contents/Resources/"
  APP_BIN="$APP_OUT/OmegaBlender.app/Contents/MacOS/OmegaBlender"
  {
    printf 'target a64macos\nom2\n'
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    studio_units
    cat "$DIR/src/appkit.om" "$DIR/src/studio_art.om" "$DIR/src/studio_print.om" \
      "$DIR/src/studio_view.om" "$DIR/src/studio_ui.om" "$DIR/src/studio_tools.om" "$DIR/src/studio_usd.om" \
      "$DIR/src/video_core.om" "$DIR/src/studio_files.om" "$DIR/src/studio_video.om" "$DIR/src/studio_image.om" "$DIR/src/studio_menu.om" \
      "$DIR/src/app_macos.om" \
      "$DIR/tests/check_app.om" "$DIR/tests/check_video.om" "$DIR/tests/check_image.om"
  } | "$OMC" --out "$APP_BIN.new"
  codesign -s - -f "$APP_BIN.new"
  chmod +x "$APP_BIN.new"
  mv "$APP_BIN.new" "$APP_BIN"
  cat > "$APP_OUT/OmegaBlender.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>OmegaBlender</string>
  <key>CFBundleIdentifier</key>
  <string>com.aienos.omega-blender</string>
  <key>CFBundleName</key>
  <string>Omega Blender</string>
  <key>CFBundleIconFile</key>
  <string>Rocket.icns</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.2</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST
  codesign -s - -f "$APP_OUT/OmegaBlender.app"
  codesign --verify --strict --deep "$APP_OUT/OmegaBlender.app"
  ls -lh "$APP_BIN"
fi
