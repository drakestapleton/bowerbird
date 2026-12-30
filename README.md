# Omega Blender

An interactive 3D editor for Apple Silicon Macs. The scene, renderer, controls, native bridge, file operations and tests are written in Pure Seeded Omega (OM-2). The application uses AppKit, Core Graphics and ImageIO through the Omega foreign function interface. Rendering runs locally on the CPU. All artwork travels with the app.

It also trims MP4 video and puts text on PNG pictures. See [Video and picture workspaces](VIDEO.md).

This is an independent editor that covers a subset of Blender workflows. It is not a port of Blender and does not match its full feature set. See [what is missing](#blender-compatibility).

![Bones, graph, cloth and key editing](evidence/expanded/editors.jpg)

## Open it

```sh
APP_OUT="$PWD/candidate/video" sh build.sh --app
open candidate/video/OmegaBlender.app
```

The app is locally ad hoc signed and not notarized. Packaged apps are not stored in Git. The first commit holds the original editor, which has an eight-object limit and none of the features below. Its package is kept in `out/` in the original working folder.

## Try the editor

1. The app opens on **Coast**. Press **Space** to see the gulls, water and clouds move. Pick **Ember** or **Indigo**, or drag the sun.
2. Switch between **Studio**, **Ink**, **Neon** and **Blueprint**. Each style renders the current meshes.
3. Open **Deform** and add **Twist**, **Array** or **Helix** nodes. **Graph** edits their connections, mutes a node or picks the output.
4. Choose **Bind** for a rig, **Bones** to edit the chain and **Make 3D** for branching bones with three-axis rotation and offsets. **Pose IK** drags a bone tip in the viewport.
5. Choose **Mesh > Add cloth grid** and press **Space**. **Physics** sets self-contact, bend stiffness, mass and damping.
6. Open one of the [example projects](examples) with **File > Open project**.

## Controls

| Action | Control |
| --- | --- |
| Select or hide an object | Click a mesh or its collection row. Use the eye for visibility and the arrows for more rows. |
| Orbit, zoom, reset, frame | Drag in Orbit mode, scroll, Command+0, or Command+. to frame the selection. |
| Move, rotate, scale | G, R, S select tools. **Transform** opens all three axes. |
| Edit vertices | Tab toggles vertex mode. Drag an orange point. Coincident points move together. |
| Edit faces and edges | The triangle tool selects a face. Extrude, inset, flip, delete, split or rotate an edge, or fill a flat boundary. |
| Duplicate or delete | Command+D or Delete. |
| Undo or redo | Command+Z or Command+Shift+Z. History holds 16 edits. |
| Animate | Space plays or pauses. I or **Set key** records the selected object. **Keys** moves, copies or deletes keys and sets interpolation. |
| Video and pictures | Command+Shift+O opens an MP4, Command+E exports it. Command+Shift+P opens a PNG, Command+Shift+E exports it. |
| Files | Command+N new, Command+O open, Command+S save as, Command+R render. |

Single-key shortcuts use the viewport's keyboard focus and US key positions. Click in the viewport after editing a field.

## Features

- **Scenes**: object, mesh, bone, group, shape and node storage grows as needed. Tests cover 300 objects and a 65,536-triangle mesh. Large scenes are limited by memory and CPU rendering speed.
- **Rigging**: bone chains, branching 3D armatures, named vertex groups, weight painting, inverse kinematics and pose keys.
- **Simulation**: rigid bodies use bounding-box contacts. Cloth supports wind, pins, floor and box contact, self-contact and bending. Simulations replay from frame 0 on every seek, so later frames take longer.
- **Node graph**: 32 position operations with branches, muting, output selection and animated amounts. This is the editor's own graph, not Blender's Geometry Nodes.
- **Shape keys**: author, animate, import and bake. A deformation bake writes 120 editable targets.
- **Animation**: one 121-frame timeline, frames 0 through 120.

## Files

- **Projects**: `.omscene` uses the lowest format version that preserves the scene, from `OMSCN002` through `OMSCN015`. The reader also accepts both `OMSCN001` layouts and checks the whole file before replacing the document. The original editor cannot open version 3 or later. There is no autosave or unsaved-changes prompt.
- **Meshes**: import OBJ or binary STL, up to 16 MiB. Export the selected mesh, or the visible scene as OBJ.
- **USD**: export the visible scene as `.usda`, static or with 121 animated samples.
- **Images**: PNG with a 1,440-pixel long edge, with an optional transparent background. GIF exports 24 frames.

## Blender compatibility

**File > Import meshes from .blend** and the two armature commands read little-endian files up to 16 MiB after decompression. Import replaces the current document and can be undone.

| Area | Imported | Not supported |
| --- | --- | --- |
| Meshes | Geometry, first material color, vertex groups, relative shape keys | Modifier evaluation, node materials, textures, curves and other object types |
| Objects | Parent hierarchies, flattened to world transforms, including animated parents | Constraints, drivers, animated shear or reflection |
| Armatures | Rest bones, a single vertex-group armature modifier, bone rotation, location on unconnected bones | Bone scale, connected-bone location, bone constraints, inverse kinematics settings |
| Actions | Legacy actions and slotted actions with one layer and strip | NLA, multiple layers or strips, F-curve modifiers |

The app cannot write `.blend` files, run Blender add-ons, render with Cycles or EEVEE, or evaluate Blender's Geometry Nodes, fluids, particles or full physics. Gzip files use the macOS zlib. Zstandard files, the default for compressed Blender 3.0 and later, need an existing Homebrew `zstd` at `/opt/homebrew/opt/zstd`.

## Build and test

Use the [Omega compiler](https://omegese.com/CURRENT.tsv) installed at `~/.local/bin/omc` or set `OMC`.

```sh
sh build.sh              # foundation, studio and video core tests
sh build.sh --app        # tests, app bundle and signature check
sh build.sh --codegen    # Linux ARM64 and x86-64 test executables, not run
```

App builds go to `candidate/expanded/`. Set `APP_OUT` to build elsewhere. Set `BLEND_FIXTURES` to a directory of uncompressed `.raw` Blender files to run the import tests. They expect the specific files listed in the [verification record](evidence/expanded/README.md).

The native check opens a real AppKit window. Use a fresh home for every run. `OMEGA_BLENDER_BACKGROUND=1` keeps the window transparent and behind others. `OMEGA_BLENDER_CHECK_PANELS=1` also opens and cancels the file panels. Tests that need a Blender file are skipped when it is absent from `$check_home/omega-blender-out`. The video and picture checks need an MP4 of at least 20 seconds with sound as `clip.mp4` and a PNG as `banner.png` in the same folder, and report `NOT_RUN` without them. `OMEGA_BLENDER_CHECK_VIDEO=1` stops after those two. They need the macOS video decoder, which some sandboxes block.

```sh
check_home=$(mktemp -d)
HOME="$check_home" OMEGA_BLENDER_CHECK=1 OMEGA_BLENDER_BACKGROUND=1 \
  "$PWD/candidate/expanded/OmegaBlender.app/Contents/MacOS/OmegaBlender"
```

## Source and art

| Source | Responsibility |
| --- | --- |
| `studio_scene`, `studio_project`, `studio_timing` | Objects, history, saved projects and keys |
| `studio_mesh`, `studio_topology`, `studio_shapes`, `studio_groups` | Mesh editing, boundaries, shape keys and vertex groups |
| `studio_effects`, `studio_branches`, `studio_fabric`, `studio_armature` | Node graph, rigid bodies, cloth and rigs |
| `studio_blend`, `studio_curves`, `studio_hierarchy`, `studio_pose_import` | Blender geometry, animation, parenting and poses |
| `studio_view`, `studio_print`, `studio_art` | Rasterization, ray tracing and styles |
| `video_core` | Omega port of part of the OpenCut classic editing core |
| `studio_video`, `studio_image` | Video and picture workspaces over AVFoundation, AppKit and CoreGraphics |
| `studio_ui`, `studio_tools`, `studio_menu`, `studio_files`, `studio_usd`, `app_macos` | Native interface and file operations |

The application and foundation sources are [MIT licensed](LICENSE). `video_core.om` is derived from OpenCut, also MIT, with its [own notice](licenses/OpenCut-MIT.txt). See [artwork credits](assets/CREDITS.md) for the bundled media. The [original verification record](evidence/README.md) applies to the preserved build in `out/`.
