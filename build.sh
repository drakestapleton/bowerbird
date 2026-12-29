#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OMC="${OMC:-$HOME/.local/bin/omc}"
OUT_DIR="${TMPDIR:-/tmp}/omega-blender-build"
mkdir -p "$OUT_DIR" "$DIR/out"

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

{
  printf 'target %s\nom2\n' "$target"
  # shellcheck disable=SC2086
  cat $LIB_UNITS "$DIR/tests/test_foundation.om"
} | "$OMC" --out "$OUT_DIR/test_foundation"

if [ "$target" = "a64macos" ]; then
  codesign -s - -f "$OUT_DIR/test_foundation"
fi
chmod +x "$OUT_DIR/test_foundation"
"$OUT_DIR/test_foundation"

{
  printf 'target %s\nom2\n' "$target"
  # shellcheck disable=SC2086
  cat $LIB_UNITS "$DIR/src/studio_scene.om" "$DIR/src/studio_example.om" \
    "$DIR/src/studio_coast.om" "$DIR/src/studio_project.om" "$DIR/tests/test_studio.om"
} | "$OMC" --out "$OUT_DIR/test_studio"
if [ "$target" = "a64macos" ]; then
  codesign -s - -f "$OUT_DIR/test_studio"
fi
chmod +x "$OUT_DIR/test_studio"
"$OUT_DIR/test_studio"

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
  "$OUT_DIR/omega-blender" > "$DIR/out/render.ppm"
  ls -lh "$DIR/out/render.ppm"
fi

if [ "${1:-}" = "--app" ]; then
  if [ "$target" != "a64macos" ]; then
    echo "interactive AppKit app build requires a64macos (got $target)" >&2
    exit 1
  fi
  mkdir -p "$DIR/out/OmegaBlender.app/Contents/MacOS" "$DIR/out/OmegaBlender.app/Contents/Resources"
  cp "$DIR/assets/"*.rgb "$DIR/assets/"*.gray "$DIR/assets/env_sky.ppm" "$DIR/assets/Rocket.icns" \
    "$DIR/assets/CREDITS.md" "$DIR/out/OmegaBlender.app/Contents/Resources/"
  APP_BIN="$DIR/out/OmegaBlender.app/Contents/MacOS/OmegaBlender"
  {
    printf 'target a64macos\nom2\n'
    # shellcheck disable=SC2086
    cat $LIB_UNITS "$DIR/src/studio_scene.om" "$DIR/src/studio_example.om" "$DIR/src/studio_coast.om" \
      "$DIR/src/studio_project.om" "$DIR/src/appkit.om" "$DIR/src/studio_art.om" "$DIR/src/studio_print.om" \
      "$DIR/src/studio_view.om" "$DIR/src/studio_ui.om" "$DIR/src/studio_menu.om" \
      "$DIR/src/studio_files.om" "$DIR/src/app_macos.om" \
      "$DIR/tests/check_app.om"
  } | "$OMC" --out "$APP_BIN.new"
  codesign -s - -f "$APP_BIN.new"
  chmod +x "$APP_BIN.new"
  mv "$APP_BIN.new" "$APP_BIN"
  cat > "$DIR/out/OmegaBlender.app/Contents/Info.plist" <<'PLIST'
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
  <string>1.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST
  codesign -s - -f "$DIR/out/OmegaBlender.app"
  codesign --verify --strict --deep "$DIR/out/OmegaBlender.app"
  ls -lh "$APP_BIN"
fi
