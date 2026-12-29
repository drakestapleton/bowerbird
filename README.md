# Omega Blender

An interactive 3D editor for Apple Silicon Macs. The scene, renderer, controls, native bridge, file operations and tests are written in Pure Seeded Omega (OM-2). The application uses AppKit, Core Graphics and ImageIO through the Omega foreign function interface. Rendering runs locally on the CPU. All artwork travels with the app.

![The editable Coast scene in Ink](evidence/workspace.jpg)

Open [OmegaBlender.app](out/OmegaBlender.app) in Finder or run `open out/OmegaBlender.app` from this directory. The build is locally ad hoc signed.

## Try the editor

1. The app opens on **Coast**. Press **Space** to see the gulls, water and clouds move. Click **Gulls** in the collection to see the three keyframes on its track.
2. Pause. Choose **Ember** or **Indigo**. Select **Sun**, drag it across the sky and scroll to resize it. The reflection follows. Press **Esc** to return to orbit. **Motion** pauses just the background. **Scenery** switches to plain paper.
3. Switch to **Blueprint** for hidden surface removal, contours, hatching and a drafting grid. Switch to **Neon** for bright edges, a striped sun and a moving perspective grid. Each style uses the current meshes. The Ink and Neon suns have independent settings.
4. Load **Rocket** and try **Studio** with Omega, Softbox, Dusk or Night lighting. **Solid** offers clay and car paint MatCaps. Choose **Basic** for a cube, sphere and cylinder, or **File > New empty scene** to start from scratch. Undo restores the previous scene.
5. Use **Render image** to save a PNG, **File > Export transparent PNG** for a cutout, or **GIF** for a looping animation. Exports run in short batches. **Cancel render**, editing the scene or resizing stops the export. Only a completed file is written.

## Controls

| Action | Control |
| --- | --- |
| Select or hide an object | Click a mesh or its collection row. Use the eye for visibility. |
| Orbit, zoom, reset | Drag in Orbit mode, scroll, or press Command+0. |
| Move, rotate around Y, scale uniformly | G, R, S select tools. Drag on a mesh, or enter values in Transform and press Return. |
| Edit vertices | Tab toggles vertex mode. Drag an orange point. Back vertices are visible and coincident points move together. |
| Edit geometry | Mirror X, Smooth or Subdivide the selected mesh. |
| Duplicate or delete | Command+D or Delete. A duplicate starts with the current pose and its own mesh. |
| Undo or redo | Command+Z or Command+Shift+Z. History holds 16 edits. |
| Change display | 1 Solid, 2 Shaded, 3 Wireframe. The four style buttons switch to Shaded. |
| Animate | Space plays or pauses. Scrub the slider or step with the arrow keys. Use I or Set key to record the selected object's transform. The minus diamond removes a key. |
| Files | Command+N new, Command+O open, Command+S save as, Command+R render. |

Single-key shortcuts use the viewport's keyboard focus and US key positions. Click in the viewport after editing a numeric field.

## Files and limits

- **Projects**: `.omscene` stores local meshes, object transforms, visibility, preset materials, keyframes, camera, playhead, selection, shading, palette and sky controls. The reader checks the whole file before replacing the document. The current writer uses `OMSCN002`. The reader also accepts the earlier `OMSCN001` layouts. Save before quitting. There is no autosave or unsaved-changes prompt.
- **Meshes**: up to eight objects, each with 3,072 vertices and 1,024 triangles. Import triangulated ASCII OBJ with positive indices or binary STL, up to 256 KiB each. Export writes the selected mesh in local coordinates. Materials and animation stay in the project. One subdivision multiplies the triangle count by four.
- **Images**: the PNG long edge is 1,440 pixels. The aspect ratio follows the viewport. The transparent option includes all visible meshes without the backdrop or floor. Wireframe uses single sampling. Other PNG exports use four samples per pixel.
- **Animation**: each object has a transform track with frames 0 through 120 and eased interpolation. GIF export samples frames 0, 5, ..., 115 at 0.10 seconds per frame, with a 640-pixel long edge. The editor restores the original transform values and playhead after export or cancellation.
- **Blender files**: **Inspect .blend** validates the header, block structure, SDNA and final `ENDB` of uncompressed little-endian files up to 16 MiB. It reports metadata only. This standalone editor covers a subset of Blender workflows. It cannot open or save Blender scenes, run add-ons, render with Cycles, or perform rigging, simulations or Geometry Nodes operations.

## Build and test

Use the [Omega compiler](https://omegese.com/CURRENT.tsv) installed at `~/.local/bin/omc` or set `OMC`. From the project directory:

```sh
sh build.sh
sh build.sh --app
open out/OmegaBlender.app
```

The first command builds and runs the foundation and studio tests. `--app` reruns them, compiles the app, bundles resources, signs the bundle and verifies the signature. The desktop target requires macOS on ARM64. The window-independent tests can also be built on Linux ARM64 or x86-64. `--render` runs a separate small command-line rendering example.

For the native AppKit test, use a fresh disposable home for every run. It opens a real window and closes it after checking the controls, images, files and event handlers. To include the real Blender fixture, first place the uncompressed ambientCG `Metal049A_1K-JPG.blend` at `$check_home/omega-blender-out/material.blend`. The synthetic Blender test always runs.

```sh
check_home=$(mktemp -d)
HOME="$check_home" OMEGA_BLENDER_CHECK=1 OMEGA_BLENDER_CHECK_PANELS=1 "$PWD/out/OmegaBlender.app/Contents/MacOS/OmegaBlender"
```

The check uses AppKit mouse events, control actions, key and scroll events, and menu actions. The panel check opens and cancels the native project panels. File round trips use test paths. Inspect the generated files in `$check_home/omega-blender-out`. See [verification](evidence/README.md) for the recorded run and its limits.

## Source and art

`src/studio_coast.om` and `src/studio_example.om` build the example meshes. `src/studio_print.om` draws the procedural scenery and stylized surfaces. `src/studio_view.om` handles rasterization, ray tracing and contours. `src/studio_scene.om` owns mesh and animation state. The application and foundation sources are [MIT licensed](LICENSE). See [artwork credits](assets/CREDITS.md) for the bundled media, including the Omega Diffusion environment, Poly Haven panoramas, Blender community MatCaps and ambientCG metal texture.
