#!/bin/sh
# SPDX-License-Identifier: MIT
# sh build.sh              run the tests that need no window and no model
# sh build.sh --engine     build the bowerbird command and its programs into build/
# sh build.sh --app        run the tests and build the app: the folder build/Bowerbird on Linux, Bowerbird.app on an Apple Silicon Mac
# sh build.sh --install    copy the programs from build/ to ~/.local/bin
# sh build.sh --light      run only the tests of the realistic look. tests/break_light.sh shows that each of them can fail
# sh build.sh --why        run only the tests of what is said when a project does not open. tests/break_why.sh shows that they can fail
# sh build.sh --chip       run only the tests of the realistic look on the graphics chip. tests/break_chip.sh shows that they can fail
# sh build.sh --materials  run only the tests of metal, glass and lamps in glTF models. tests/break_materials.sh shows that they can fail
# sh build.sh --music    run only the tests of music, small sounds, volume= and duck. tests/break_music.sh shows that they can fail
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

# An x86-64 processor from about 2013 on has a multiply-add instruction. Without this flag Omega does it in software,
# with the same results and about a third of the speed. The programs then need such a processor.
CHIP=""
if [ "$target" = x86linux ] && [ "${1:-}" != "--codegen" ] && grep -qw fma /proc/cpuinfo 2>/dev/null; then
  CHIP="--chip x64-linux"
fi
export CHIP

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
    "$DIR/src/studio_effects.om" "$DIR/src/studio_finish.om" "$DIR/src/studio_nature.om" "$DIR/src/project_marks.om" "$DIR/src/studio_project.om" "$DIR/src/project_why.om" "$DIR/src/studio_mesh.om" \
    "$DIR/src/studio_shapes.om" "$DIR/src/studio_fabric.om" "$DIR/src/studio_groups.om" \
    "$DIR/src/studio_blend.om" "$DIR/src/studio_curves.om" "$DIR/src/studio_armature.om" \
    "$DIR/src/studio_timing.om" "$DIR/src/studio_pose_import.om" "$DIR/src/studio_hierarchy.om" \
    "$DIR/src/studio_topology.om" "$DIR/src/studio_branches.om" "$DIR/src/studio_look.om"
}

# The shared renderer: no window, so it also builds on Linux.
RENDER_UNITS="
  $DIR/src/studio_text.om
  $DIR/src/studio_sky.om
  $DIR/src/studio_art.om
  $DIR/src/studio_print.om
  $DIR/src/studio_view.om
"

# The realistic look, for bowerbird-still.
PATH_UNITS="
  $DIR/src/path_math.om
  $DIR/src/path_tree.om
  $DIR/src/path_land.om
  $DIR/src/path_sky.om
  $DIR/src/path_room.om
  $DIR/src/path_scene.om
  $DIR/src/path_lamps.om
  $DIR/src/path_dye.om
  $DIR/src/path_skin.om
  $DIR/src/path_round.om
  $DIR/src/path_way.om
  $DIR/src/path_learn.om
  $DIR/src/path_surface.om
  $DIR/src/path_leaf.om
  $DIR/src/path_ground.om
  $DIR/src/path_vault.om
  $DIR/src/path_grass.om
  $DIR/src/path_water.om
  $DIR/src/path_trace.om
  $DIR/src/path_wear.om
  $DIR/src/path_inside.om
  $DIR/src/path_clean.om
  $DIR/src/path_mend.om
  $DIR/src/path_more.om
  $DIR/src/path_mist.om
  $DIR/src/path_frame.om
"

# The window app. src/mac or src/linux answers the messages that the shared files send.
app_shared() {
  cat "$DIR/src/studio_text.om" "$DIR/src/bridge.om"
}

app_main() {
  cat "$DIR/src/studio_sky.om" "$DIR/src/studio_art.om" \
    "$DIR/src/studio_print.om" "$DIR/src/studio_view.om" "$DIR/src/studio_screen.om" "$DIR/src/studio_ui.om" \
    "$DIR/src/studio_tools.om" "$DIR/src/studio_usd.om" "$DIR/src/video_core.om" "$DIR/src/studio_files.om" \
    "$DIR/src/studio_video.om" "$DIR/src/studio_image.om" "$DIR/src/studio_create.om" "$DIR/src/studio_family.om" "$DIR/src/studio_model.om" "$DIR/src/studio_menu.om" "$DIR/src/studio_moves.om" \
    "$DIR/src/app.om" "$DIR/tests/check_app.om" "$DIR/tests/check_video.om" "$DIR/tests/check_image.om"
}

# app_memory SYSTEM: at_NAME gives the place of an array to the window's side. On a Mac that is its address.
# On Linux it is the array's number and an offset, and these functions read and write by that number.
app_memory() {
  { studio_units; app_shared; app_main; cat "$DIR/src/linux/"*.om; } | grep -oE '\bat_[a-z_]+ ' | sort -u | sed 's/^at_//; s/ $//' |
    awk -v side="$1" -v globals="$({ studio_units; app_shared; app_main; } | awk '$1 == "global" && $3 == "uchar" { printf "%s ", $2 }')" '
    BEGIN { n = split(globals, g, " "); for (i = 1; i <= n; i++) is_global[g[i]] = 1 }
    is_global[$1] { name[++count] = $1 }
    END {
      for (i = 1; i <= count; i++) {
        printf "fn at_%s off ulong n ulong to ulong\n", name[i]
        if (side == "mac") printf "ret ulong libptr %s off n\nend\n\n", name[i]
        else printf "if gt add off n len %s\ntrap 3\nend\nret or shl ulong %d 40 off\nend\n\n", name[i], i + 1
      }
      if (side == "mac") exit
      printf "fn at_store off ulong to ulong\nret or shl ulong 1 40 off\nend\n\n"
      printf "fn k_peek a ulong to uchar\nk = shr a 40\ni = and a 1099511627775\nif eq k 1\nret get store i\nend\n"
      for (i = 1; i <= count; i++) printf "if eq k %d\nret get %s i\nend\n", i + 1, name[i]
      printf "trap 3\nend\n\n"
      printf "fn k_poke a ulong v uchar to void\nk = shr a 40\ni = and a 1099511627775\nif eq k 1\nput store i v\nret\nend\n"
      for (i = 1; i <= count; i++) printf "if eq k %d\nput %s i v\nret\nend\n", i + 1, name[i]
      printf "trap 3\nend\n\n"
      printf "note Bytes from place a into the store.\nfn mem_in a ulong n ulong target ulong to void\nif eq n 0\nret\nend\nk = shr a 40\ni = and a 1099511627775\n"
      printf "if eq k 1\nfor j ulong n bound 4294967296\nput store add target j get store add i j\nend\nret\nend\n"
      for (i = 1; i <= count; i++) printf "if eq k %d\nfor j ulong n bound 4294967296\nput store add target j get %s add i j\nend\nret\nend\n", i + 1, name[i]
      printf "trap 3\nend\n\n"
      printf "note Bytes from the store to place a.\nfn mem_out source ulong a ulong n ulong to void\nif eq n 0\nret\nend\nk = shr a 40\ni = and a 1099511627775\n"
      printf "if eq k 1\nfor j ulong n bound 4294967296\nput store add i j get store add source j\nend\nret\nend\n"
      for (i = 1; i <= count; i++) printf "if eq k %d\nfor j ulong n bound 4294967296\nput %s add i j get store add source j\nend\nret\nend\n", i + 1, name[i]
      printf "trap 3\nend\n"
    }'
}

# app_names: every N_... and F_... that src/linux uses gets a number, and its name goes into one table.
# In an N_ name an underscore stands for a colon. An F_ name is taken as it is.
app_names() {
  { cat "$DIR/src/linux/"*.om | sed -n 's/^note NAME \(N_[a-z_A-Z]*\) \(.*\)$/A_\1 \2/p'
    cat "$DIR/src/linux/"*.om | grep -oE '\b[NF]_[A-Za-z0-9_]+' | sort -u
    { app_shared; app_main; } | sed -n 's/^text [a-z_0-9]* "\([A-Za-z_][A-Za-z0-9_:]*\)"$/T_\1/p' | sort -u
  } | awk '
    /^A_/ { alias[substr($1, 3)] = $2; next }
    { kind = substr($0, 1, 1); word = substr($0, 3) }
    kind == "N" { gsub(/_/, ":", word); if ($0 in alias) word = alias[$0] }
    { if (!(word in number)) { if (kind == "T") next; number[word] = ++count; table = table word "|" }
      if (kind != "T") printf "const %s ulong %d\n", $0, number[word] }
    END { printf "text KIT_NAMES \"%s\"\n", table }'
}

app_source() {
  printf 'target %s\nom2\n' "$1"
  # shellcheck disable=SC2086
  cat $LIB_UNITS
  studio_units
  app_shared
  if [ "$1" = a64macos ]; then
    cat "$DIR/src/mac/appkit.om"
    app_main
    cat "$DIR/src/mac/unpack.om"
    app_memory mac
  else
    app_names
    for part in core draw x11 files views loop media calls zstd; do
      cat "$DIR/src/linux/kit_$part.om"
    done
    app_main
    cat "$DIR/src/linux/kit_start.om"
    app_memory linux
  fi
}

compile_app() {
  app_source "$1" | "$OMC" $CHIP --out "$2"
}

# chip_unit: the realistic look as code for the graphics chip of an NVIDIA GB10, with everything that starts it. src/chip has a small compiler,
# written in Omega, that reads the same path_*.om files as the processor's program. It runs here, on the computer that builds.
chip_unit() {
  c="$DIR/src/chip"; n="$DIR/engine/support/gpu/nvidia/native"
  if [ -z "${chip_ready:-}" ]; then
    chip_ready=1
    { printf 'target %s\nom2\n' "$target"
      cat "$c/chip_words.om" "$c/chip_steps.om" "$c/chip_flow.om" "$c/chip_tidy.om" "$c/chip_place.om" "$c/chip_code.om" "$c/chip_main.om"
    } | "$OMC" $CHIP --out "$OUT_DIR/chip_compiler"
    if [ "$target" = a64macos ]; then codesign -s - -f "$OUT_DIR/chip_compiler"; fi
    chmod +x "$OUT_DIR/chip_compiler"
    world="$DIR/src/bli_math_base.om $DIR/src/bli_render.om $DIR/src/bli_studio_render.om"
    # shellcheck disable=SC2086
    cat "$c/on_math.om" "$c/on_ray.om" "$c/on_grass.om" "$c/on_skin.om" "$c/on_places.om" "$c/on_park.om" "$c/on_path.om" "$c/on_picture.om" "$c/on_sheets.om" $world "$DIR/src/studio_scene.om" "$DIR/src/studio_nature.om" "$DIR/src/studio_sky.om" "$DIR/src/studio_art.om" $PATH_UNITS > "$OUT_DIR/chip_paths.txt"
    # shellcheck disable=SC2086
    cat "$c/on_math.om" "$c/on_sheets.om" "$c/on_clean.om" $world $PATH_UNITS > "$OUT_DIR/chip_tidy.txt"
    "$OUT_DIR/chip_compiler" < "$OUT_DIR/chip_paths.txt" > "$OUT_DIR/chip_paths.om"
    "$OUT_DIR/chip_compiler" < "$OUT_DIR/chip_tidy.txt" > "$OUT_DIR/chip_tidy.om"
    cat "$n/nvrm/context.om" "$n/blackwell/vector.om" "$n/blackwell/launch.om" "$n/blackwell/batch.om" | grep -v '^om2$' > "$OUT_DIR/chip.new"
    { cat "$c/on_sheets.om"; sed -n '/^global sh_/p;/^const DO_/p' "$c/on_clean.om"
      cat "$c/on_open.om" "$c/on_stack.om" "$OUT_DIR/chip_paths.om" "$OUT_DIR/chip_tidy.om" "$c/on_two.om" "$c/on_launch.om" "$c/on_draw.om" "$DIR/tools/on_chip.om"
    } >> "$OUT_DIR/chip.new"
    mv "$OUT_DIR/chip.new" "$OUT_DIR/chip.om"
  fi
}

# compile_render TARGET MAIN OUT [UNIT...]: a program over the shared renderer, with more units before MAIN
compile_render() {
  cores=linux
  if [ "$1" = a64macos ]; then cores=mac; fi
  where=/dev/null
  case "$2" in
    */still.om)
      where="$DIR/tools/on_none.om"
      if [ "$1" = a64linux ]; then chip_unit; where="$OUT_DIR/chip.om"; fi
      ;;
  esac
  {
    printf 'target %s\nom2\n' "$1"
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    studio_units
    # shellcheck disable=SC2086
    cat $RENDER_UNITS
    # shellcheck disable=SC2086
    cat $PATH_UNITS "$DIR/tools/look_words.om" "$DIR/tools/cores_$cores.om"
    cat "${4:-/dev/null}" "${5:-/dev/null}" "$where"
    grep -v '^om2$' "$2"
  } | "$OMC" $CHIP --out "$3"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$3"
  fi
  chmod +x "$3"
}

compile_video_test() {
  {
    printf 'target %s\nom2\n' "$1"
    cat "$DIR/src/video_core.om" "$DIR/tests/test_video.om"
  } | "$OMC" $CHIP --out "$2"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$2"
  fi
  chmod +x "$2"
}

compile_camera_test() {
  { printf 'target %s\nom2\n' "$1"; cat "$DIR/tools/camera_path.om" "$DIR/tests/test_camera.om"; } | "$OMC" $CHIP --out "$2"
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
  } | "$OMC" $CHIP --out "$3"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$3"
  fi
  chmod +x "$3"
}

# compile_sum TARGET OUT: SHA-256 of standard input, for the test of the film record.
compile_sum() {
  {
    printf 'target %s\nom2\n' "$1"
    cat "$DIR/engine/support/gpu/tile/sha256_dyn.om" "$DIR/tools/sum.om" "$DIR/tests/test_sum.om"
  } | "$OMC" $CHIP --out "$2"
  if [ "$1" = "a64macos" ]; then
    codesign -s - -f "$2"
  fi
  chmod +x "$2"
}

# compile_film TARGET OUT: joins and trims films without encoding them again.
compile_film() {
  {
    printf 'target %s\nom2\n' "$1"
    cat "$DIR/src/film/mp4_io.om" "$DIR/src/film/mp4_box.om" "$DIR/src/film/mp4_plan.om" "$DIR/src/film/mp4_write.om" "$DIR/tools/film.om"
  } | "$OMC" $CHIP --out "$2"
}

# The scene language: things, placing, movement, and the language model that can write it.
SCENE_UNITS="
  $DIR/src/scene_shapes.om
  $DIR/src/scene_things.om
  $DIR/src/scene_nature.om
  $DIR/src/scene_built.om
  $DIR/src/scene_living.om
  $DIR/src/scene_stars.om
  $DIR/src/scene_lights.om
  $DIR/src/scene_cast.om
  $DIR/src/scene_people.om
  $DIR/src/scene_goods.om
  $DIR/src/scene_words.om
  $DIR/src/scene_air.om
  $DIR/src/scene_place.om
  $DIR/src/scene_feel.om
  $DIR/src/scene_motion.om
  $DIR/src/scene_view.om
  $DIR/src/scene_build.om
  $DIR/src/scene_json.om
  $DIR/src/scene_model.om
  $DIR/src/scene_guide.om
  $DIR/src/scene_match.om
  $DIR/src/scene_act.om
  $DIR/src/scene_mend.om
  $DIR/src/scene_sense.om
  $DIR/src/scene_apart.om
  $DIR/src/scene_check.om
  $DIR/src/scene_finish.om
"

# compile_scene TARGET MAIN OUT: a program over the scene language, with no window and no renderer
compile_scene() {
  {
    printf 'target %s\nom2\n' "$1"
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    studio_units
    # shellcheck disable=SC2086
    cat $SCENE_UNITS
    grep -v '^om2$' "$2"
  } | "$OMC" $CHIP --out "$3"
  if [ "$1" = "a64macos" ] && command -v codesign >/dev/null 2>&1; then
    codesign -s - -f "$3"
  fi
  chmod +x "$3"
}

# compile_model TARGET OUT: opens glTF models as projects and saves projects as .glb.
compile_model() {
  {
    printf 'target %s\nom2\n' "$1"
    # shellcheck disable=SC2086
    cat $LIB_UNITS
    studio_units
    for part in json file png jpeg look finish mesh nodes build open save; do
      cat "$DIR/src/gltf/gltf_$part.om"
    done
    grep -v '^om2$' "$DIR/tools/model.om"
  } | "$OMC" $CHIP --out "$2"
  if [ "$1" = a64macos ] && command -v codesign >/dev/null 2>&1; then
    codesign -s - -f "$2"
  fi
  chmod +x "$2"
}

# The music and the small sounds: desk, instruments, plan, tune, band, notes and effects.
MUSIC_UNITS="$DIR/src/music/music_math.om $DIR/src/music/music_bus.om $DIR/src/music/music_master.om $DIR/src/music/music_voices.om
  $DIR/src/music/music_plan.om $DIR/src/music/music_tune.om $DIR/src/music/music_band.om $DIR/src/music/music_notes.om
  $DIR/src/music/music_words.om $DIR/src/music/sound_tools.om $DIR/src/music/sound_kinds.om"

# compile_music TARGET OUT: makes music and small sounds.
compile_music() {
  {
    printf 'target %s\nom2\n' "$1"
    # shellcheck disable=SC2086
    cat $MUSIC_UNITS
    grep -v '^om2$' "$DIR/tools/music.om"
  } | "$OMC" $CHIP --out "$2"
  if [ "$1" = a64macos ] && command -v codesign >/dev/null 2>&1; then
    codesign -s - -f "$2"
  fi
  chmod +x "$2"
}

build_programs() {
  sh "$DIR/engine/programs.sh" "$1" "$2"
  compile_render "$1" "$DIR/tools/still.om" "$2/bowerbird-still" "$DIR/tools/camera_path.om" "$DIR/tools/still_camera.om"
  compile_film "$1" "$2/bowerbird-film"
  compile_model "$1" "$2/bowerbird-model"
  compile_music "$1" "$2/bowerbird-music"
  compile_scene "$1" "$DIR/tools/scene.om" "$2/bowerbird-scene"
}

# build_linux_app TARGET FOLDER PROGRAMS: a folder that runs from anywhere.
build_linux_app() {
  mkdir -p "$2/assets" "$2/programs"
  for name in bowerbird bowerbird-paint bowerbird-listen bowerbird-speak bowerbird-still bowerbird-film bowerbird-model bowerbird-music bowerbird-scene; do
    cp "$3/$name" "$2/programs/$name.new"
    mv "$2/programs/$name.new" "$2/programs/$name"
  done
  cp "$DIR/assets/"*.rgb "$DIR/assets/"*.gray "$DIR/assets/env_sky.ppm" "$DIR/assets/"*.ttf \
    "$DIR/assets/CREDITS.md" "$DIR/licenses/OpenCut-MIT.txt" "$DIR/licenses/Liberation-OFL.txt" "$2/assets/"
  compile_app "$1" "$2/Bowerbird.new"
  chmod +x "$2/Bowerbird.new"
  mv "$2/Bowerbird.new" "$2/Bowerbird"
  ls -l "$2/Bowerbird"
}

# light_tests STILL: the realistic look against answers worked out by hand, then from the command line.
light_tests() {
  compile_render "$target" "$DIR/tests/make_glass.om" "$OUT_DIR/make_glass"
  "$OUT_DIR/make_glass" | cmp - "$DIR/examples/Glass.omscene"
  compile_render "$target" "$DIR/tests/test_path.om" "$OUT_DIR/test_path"
  "$OUT_DIR/test_path"
  sh "$DIR/tests/light.sh" "$1" "$DIR"
}

# music_tests PROGRAMS: music and small sounds, measured by a program that shares nothing with the one that made them.
music_tests() {
  # shellcheck disable=SC2086
  { printf 'target %s\nom2\n' "$target"; grep -v '^om2$' "$DIR/tests/test_music.om"; } | "$OMC" $CHIP --out "$OUT_DIR/test_music"
  chmod +x "$OUT_DIR/test_music"
  sh "$DIR/tests/music.sh" "$1" "$OUT_DIR/test_music"
}

PROGRAMS="bowerbird bowerbird-paint bowerbird-paint-gb10 bowerbird-listen bowerbird-speak bowerbird-still bowerbird-film bowerbird-model bowerbird-music bowerbird-scene"

case "${1:-}" in
  "" | --app | --render) ;;
  --music)
    sh "$DIR/engine/programs.sh" "$target" "$OUT_DIR/programs" > "$OUT_DIR/programs.log"
    compile_film "$target" "$OUT_DIR/programs/bowerbird-film"
    compile_music "$target" "$OUT_DIR/programs/bowerbird-music"
    music_tests "$OUT_DIR/programs"
    exit 0
    ;;
  --codegen)
    for arch in a64linux x86linux; do
      for suite in foundation studio blend finish nature; do
        compile_test "$arch" "$suite" "$OUT_DIR/$arch-$suite"
      done
      compile_video_test "$arch" "$OUT_DIR/$arch-video"
      compile_sum "$arch" "$OUT_DIR/$arch-sum"
      compile_camera_test "$arch" "$OUT_DIR/$arch-camera"
      compile_render "$arch" "$DIR/tests/test_path.om" "$OUT_DIR/$arch-path"
      compile_scene "$arch" "$DIR/tests/test_scene.om" "$OUT_DIR/$arch-scene"
      build_programs "$arch" "$OUT_DIR/$arch"
      compile_app "$arch" "$OUT_DIR/$arch/Bowerbird"
    done
    # codesign is only on a Mac, so elsewhere these files are compiled but cannot start.
    sh "$DIR/engine/programs.sh" a64macos "$OUT_DIR/a64macos"
    { printf 'target a64macos\nom2\n'; cat "$DIR/src/film/mp4_io.om" "$DIR/src/film/mp4_box.om" "$DIR/src/film/mp4_plan.om" "$DIR/src/film/mp4_write.om" "$DIR/tools/film.om"; } |
      "$OMC" --out "$OUT_DIR/a64macos/bowerbird-film"
    compile_model a64macos "$OUT_DIR/a64macos/bowerbird-model"
    compile_music a64macos "$OUT_DIR/a64macos/bowerbird-music"
    compile_app a64macos "$OUT_DIR/a64macos/Bowerbird"
    ls -l "$OUT_DIR"/a64linux* "$OUT_DIR"/x86linux* "$OUT_DIR/a64macos"
    exit 0
    ;;
  --engine)
    build_programs "$target" "$DIR/build"
    exit 0
    ;;
  --why)
    mkdir -p "$OUT_DIR/programs"
    compile_render "$target" "$DIR/tools/still.om" "$OUT_DIR/programs/bowerbird-still" "$DIR/tools/camera_path.om" "$DIR/tools/still_camera.om"
    compile_model "$target" "$OUT_DIR/programs/bowerbird-model"
    sh "$DIR/tests/why.sh" "$OUT_DIR/programs" "$DIR"
    exit 0
    ;;
  --light)
    mkdir -p "$OUT_DIR/programs"
    compile_render "$target" "$DIR/tools/still.om" "$OUT_DIR/programs/bowerbird-still" "$DIR/tools/camera_path.om" "$DIR/tools/still_camera.om"
    compile_scene "$target" "$DIR/tools/scene.om" "$OUT_DIR/programs/bowerbird-scene"
    light_tests "$OUT_DIR/programs/bowerbird-still"
    exit 0
    ;;
  --chip)
    mkdir -p "$OUT_DIR/programs"
    compile_render "$target" "$DIR/tools/still.om" "$OUT_DIR/programs/bowerbird-still" "$DIR/tools/camera_path.om" "$DIR/tools/still_camera.om"
    compile_scene "$target" "$DIR/tools/scene.om" "$OUT_DIR/programs/bowerbird-scene"
    sh "$DIR/tests/chip.sh" "$OUT_DIR/programs" "$DIR"
    exit 0
    ;;
  --materials)
    mkdir -p "$OUT_DIR/programs"
    compile_render "$target" "$DIR/tools/still.om" "$OUT_DIR/programs/bowerbird-still" "$DIR/tools/camera_path.om" "$DIR/tools/still_camera.om"
    compile_model "$target" "$OUT_DIR/programs/bowerbird-model"
    sh "$DIR/tests/materials.sh" "$OUT_DIR/programs" "$DIR"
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
    mkdir -p "$HOME/.local/share/bowerbird/assets"
    cp "$DIR/assets/"*.rgb "$DIR/assets/"*.gray "$DIR/assets/env_sky.ppm" "$DIR/assets/CREDITS.md" "$HOME/.local/share/bowerbird/assets/"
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
compile_test "$target" finish "$OUT_DIR/test_finish"
"$OUT_DIR/test_finish" < "$DIR/examples/Rigged.omscene"
compile_test "$target" nature "$OUT_DIR/test_nature"
"$OUT_DIR/test_nature" < "$DIR/examples/Rigged.omscene"
compile_render "$target" "$DIR/tests/test_sky.om" "$OUT_DIR/test_sky"
"$OUT_DIR/test_sky"
compile_camera_test "$target" "$OUT_DIR/test_camera"
"$OUT_DIR/test_camera"
build_programs "$target" "$OUT_DIR/programs" > "$OUT_DIR/programs.log"
sh "$DIR/tests/commands.sh" "$OUT_DIR/programs/bowerbird"
sh "$DIR/tests/render.sh" "$OUT_DIR/programs/bowerbird-still" "$DIR"
sh "$DIR/tests/why.sh" "$OUT_DIR/programs" "$DIR"
light_tests "$OUT_DIR/programs/bowerbird-still"
sh "$DIR/tests/chip.sh" "$OUT_DIR/programs" "$DIR"
sh "$DIR/tests/film.sh" "$OUT_DIR/programs" "$DIR"
sh "$DIR/tests/film_fades.sh" "$OUT_DIR/programs"
sh "$DIR/tests/film_write.sh" "$OUT_DIR/programs" "$DIR"
music_tests "$OUT_DIR/programs"
compile_sum "$target" "$OUT_DIR/test_sum"
sh "$DIR/tests/film_record.sh" "$OUT_DIR/programs" "$DIR" "$OUT_DIR/test_sum"
sh "$DIR/tests/camera.sh" "$OUT_DIR/programs" "$DIR"
sh "$DIR/tests/model.sh" "$OUT_DIR/programs" "$DIR"
sh "$DIR/tests/materials.sh" "$OUT_DIR/programs" "$DIR"
compile_scene "$target" "$DIR/tests/test_scene.om" "$OUT_DIR/test_scene"
"$OUT_DIR/test_scene"
sh "$DIR/tests/build.sh" "$OUT_DIR/programs" "$DIR"
{ printf 'target %s\n' "$target"; cat "$DIR/tests/fake_writer.om"; } | "$OMC" $CHIP --out "$OUT_DIR/fake_writer"
if [ "$target" = "a64macos" ] && command -v codesign >/dev/null 2>&1; then codesign -s - -f "$OUT_DIR/fake_writer"; fi
chmod +x "$OUT_DIR/fake_writer"
sh "$DIR/tests/scene.sh" "$OUT_DIR/programs" "$OUT_DIR/fake_writer"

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
  } | "$OMC" $CHIP --out "$OUT_DIR/bowerbird"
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
    build_linux_app "$target" "$DIR/build/Bowerbird" "$OUT_DIR/programs"
    exit 0
  fi
  mkdir -p "$APP_OUT/Bowerbird.app/Contents/MacOS" "$APP_OUT/Bowerbird.app/Contents/Resources" "$APP_OUT/Bowerbird.app/Contents/Helpers"
  for name in bowerbird bowerbird-paint bowerbird-listen bowerbird-speak bowerbird-still bowerbird-film bowerbird-model bowerbird-music bowerbird-scene; do
    cp "$OUT_DIR/programs/$name" "$APP_OUT/Bowerbird.app/Contents/Helpers/$name"
  done
  cp "$DIR/assets/"*.rgb "$DIR/assets/"*.gray "$DIR/assets/env_sky.ppm" "$DIR/assets/Rocket.icns" \
    "$DIR/assets/CREDITS.md" "$DIR/licenses/OpenCut-MIT.txt" "$APP_OUT/Bowerbird.app/Contents/Resources/"
  APP_BIN="$APP_OUT/Bowerbird.app/Contents/MacOS/Bowerbird"
  compile_app a64macos "$APP_BIN.new"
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
