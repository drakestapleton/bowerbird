#!/bin/sh
# SPDX-License-Identifier: MIT
# sh build.sh              run the tests that need no window and no model
# sh build.sh --engine     build the bowerbird command and its programs into build/
# sh build.sh --app        run the tests and build Bowerbird.app with the programs inside (Apple Silicon Mac)
# sh build.sh --install    copy the programs from build/ to ~/.local/bin
# sh build.sh --codegen    compile everything for every supported computer, without running it
set -eu

DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OMC="${OMC:-$HOME/.local/bin/omc}"
APP_OUT="${APP_OUT:-$DIR/build}"
OUT_DIR="${TMPDIR:-/tmp}/bowerbird-build"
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

# The shared renderer: no window, so it also builds on Linux.
RENDER_UNITS="
  $DIR/src/studio_text.om
  $DIR/src/studio_sky.om
  $DIR/src/studio_art.om
  $DIR/src/studio_print.om
  $DIR/src/studio_view.om
"

app_units() {
  cat "$DIR/src/studio_text.om" "$DIR/src/appkit.om" "$DIR/src/studio_sky.om" "$DIR/src/studio_art.om" \
    "$DIR/src/studio_print.om" "$DIR/src/studio_view.om" "$DIR/src/studio_screen.om" "$DIR/src/studio_ui.om" \
    "$DIR/src/studio_tools.om" "$DIR/src/studio_usd.om" "$DIR/src/video_core.om" "$DIR/src/studio_files.om" \
    "$DIR/src/studio_video.om" "$DIR/src/studio_image.om" "$DIR/src/studio_create.om" "$DIR/src/studio_menu.om" \
    "$DIR/src/app_macos.om" "$DIR/tests/check_app.om" "$DIR/tests/check_video.om" "$DIR/tests/check_image.om"
}

compile_app() {
  {
    printf 'target a64macos\nom2\n'
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    studio_units
    app_units
  } | "$OMC" --out "$1"
}

# compile_render TARGET MAIN OUT: a program over the shared renderer
compile_render() {
  {
    printf 'target %s\nom2\n' "$1"
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    studio_units
    # shellcheck disable=SC2086
    cat $RENDER_UNITS
    grep -v '^om2$' "$2"
  } | "$OMC" --out "$3"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$3"
  fi
  chmod +x "$3"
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

build_programs() {
  sh "$DIR/engine/programs.sh" "$1" "$2"
  compile_render "$1" "$DIR/tools/still.om" "$2/bowerbird-still"
}

PROGRAMS="bowerbird bowerbird-paint bowerbird-paint-gb10 bowerbird-listen bowerbird-speak bowerbird-still"

case "${1:-}" in
  "" | --app | --render) ;;
  --codegen)
    for arch in a64linux x86linux; do
      for suite in foundation studio blend; do
        compile_test "$arch" "$suite" "$OUT_DIR/$arch-$suite"
      done
      compile_video_test "$arch" "$OUT_DIR/$arch-video"
      build_programs "$arch" "$OUT_DIR/$arch"
    done
    # codesign is only on a Mac, so elsewhere these files are compiled but cannot start.
    sh "$DIR/engine/programs.sh" a64macos "$OUT_DIR/a64macos"
    compile_app "$OUT_DIR/a64macos/Bowerbird"
    ls -l "$OUT_DIR"/a64linux* "$OUT_DIR"/x86linux* "$OUT_DIR/a64macos"
    exit 0
    ;;
  --engine)
    build_programs "$target" "$DIR/build"
    exit 0
    ;;
  --install)
    test -x "$DIR/build/bowerbird" || { echo "run sh build.sh --engine first" >&2; exit 1; }
    mkdir -p "$HOME/.local/bin"
    for name in $PROGRAMS; do
      if [ -x "$DIR/build/$name" ]; then
        cp "$DIR/build/$name" "$HOME/.local/bin/$name.new"
        mv "$HOME/.local/bin/$name.new" "$HOME/.local/bin/$name"
        echo "installed ~/.local/bin/$name"
      fi
    done
    exit 0
    ;;
  *)
    echo "unknown option: $1" >&2
    exit 2
    ;;
esac

for suite in foundation studio; do
  compile_test "$target" "$suite" "$OUT_DIR/test_$suite"
  "$OUT_DIR/test_$suite"
done
compile_video_test "$target" "$OUT_DIR/test_video"
"$OUT_DIR/test_video" < "$DIR/tests/opencut_vectors.txt"
compile_render "$target" "$DIR/tests/test_sky.om" "$OUT_DIR/test_sky"
"$OUT_DIR/test_sky"
build_programs "$target" "$OUT_DIR/programs" > "$OUT_DIR/programs.log"
sh "$DIR/tests/commands.sh" "$OUT_DIR/programs/bowerbird"
sh "$DIR/tests/render.sh" "$OUT_DIR/programs/bowerbird-still" "$DIR"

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
  } | "$OMC" --out "$OUT_DIR/bowerbird"
  if [ "$target" = "a64macos" ]; then
    codesign -s - -f "$OUT_DIR/bowerbird"
  fi
  chmod +x "$OUT_DIR/bowerbird"
  mkdir -p "$APP_OUT"
  "$OUT_DIR/bowerbird" > "$APP_OUT/render.ppm"
  ls -lh "$APP_OUT/render.ppm"
fi

if [ "${1:-}" = "--app" ]; then
  if [ "$target" != "a64macos" ]; then
    echo "interactive AppKit app build requires a64macos (got $target)" >&2
    exit 1
  fi
  mkdir -p "$APP_OUT/Bowerbird.app/Contents/MacOS" "$APP_OUT/Bowerbird.app/Contents/Resources" "$APP_OUT/Bowerbird.app/Contents/Helpers"
  for name in bowerbird bowerbird-paint bowerbird-listen bowerbird-speak; do
    cp "$OUT_DIR/programs/$name" "$APP_OUT/Bowerbird.app/Contents/Helpers/$name"
  done
  cp "$DIR/assets/"*.rgb "$DIR/assets/"*.gray "$DIR/assets/env_sky.ppm" "$DIR/assets/Rocket.icns" \
    "$DIR/assets/CREDITS.md" "$DIR/licenses/OpenCut-MIT.txt" "$APP_OUT/Bowerbird.app/Contents/Resources/"
  APP_BIN="$APP_OUT/Bowerbird.app/Contents/MacOS/Bowerbird"
  compile_app "$APP_BIN.new"
  codesign -s - -f "$APP_BIN.new"
  chmod +x "$APP_BIN.new"
  mv "$APP_BIN.new" "$APP_BIN"
  cat > "$APP_OUT/Bowerbird.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>Bowerbird</string>
  <key>CFBundleIdentifier</key>
  <string>com.aienos.bowerbird</string>
  <key>CFBundleName</key>
  <string>Bowerbird</string>
  <key>CFBundleIconFile</key>
  <string>Rocket.icns</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>2.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST
  codesign -s - -f "$APP_OUT/Bowerbird.app"
  codesign --verify --strict --deep "$APP_OUT/Bowerbird.app"
  ls -lh "$APP_BIN"
fi
