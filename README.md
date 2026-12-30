# Bowerbird

Bowerbirds collect bright things and build a stage out of them. Bowerbird is my studio for making things on an Apple Silicon Mac: 3D scenes, animation, video, pictures and captions, with Omega Diffusion built in to draw what you describe.

![A satin bowerbird with blue beads, drawn by Bowerbird on a CPU](docs/bird.jpg)

I drew this with Bowerbird on December 30, 2026, on a CPU with no graphics card, in 4 minutes 9 seconds on ten cores:

```sh
bowerbird picture bird.png "a satin bowerbird beside its bower of twigs decorated with blue bottle caps and flowers, forest floor, soft morning light, photograph" 512x512 11
```

Everything is written in [Omega](https://omegese.com). There is no Python, no CUDA and no web service. I use artificial intelligence in my work on it.

## What it does

| Part | What you can do |
| --- | --- |
| **3D** | Build, bend, rig and animate meshes. Cloth, falling bodies, a node graph, four render styles. Export PNG, GIF, OBJ and USD. |
| **Video** | Cut and trim an MP4 without losing quality. |
| **Pictures** | Put text on a PNG. |
| **Create** | Describe a picture and get it. Describe a sky and it lights your 3D scene. Get captions from the speech in a video. |

![A sunrise lake drawn from words, then the same lake behind and on a 3D rocket](docs/sky-scene.jpg)

On the left is what the engine drew for "sunrise over misty mountains and a calm lake". On the right is a 3D scene that uses it as its sky and its light. Look at the rocket's window.

![Six example projects](docs/examples.jpg)

These are six of the [example projects](examples), rendered by `bowerbird-still` with no window.

## What works and what I have not checked

| Part | State |
| --- | --- |
| 3D, animation, project files, video cutting rules | Tests pass on Linux ARM64 and passed on an Apple M2 |
| The Mac app before the Create menu | Passed its full window check on an Apple M2 on December 30, 2026 ([record](evidence/video/README.md)) |
| The Mac app with the Create menu | **Compiled, not run yet** |
| Drawing on a CPU, skies, speech, listening, captions | Run on a DGX Spark (Linux ARM64) on December 30, 2026 |
| The same programs on a Mac and on Linux x86-64 | Compiled, not run yet |
| 3D scenes on Linux x86-64 | **Not working.** The scene test fails there, under an x86-64 emulator |
| Drawing on the GB10 GPU | Compiled here. It ran in my omega-mv repository, not from this one |

The app is signed only for local use and Apple has not notarized it. It has no autosave. Projects do not store a described sky, so keep the PNG.

## Build it

You need the [Omega compiler](https://omegese.com/CURRENT.tsv) at `~/.local/bin/omc`, or set `OMC`.

```sh
sh build.sh              # tests, no window and no model needed
sh build.sh --app        # tests, then build/Bowerbird.app on an Apple Silicon Mac
sh build.sh --engine     # the bowerbird command and its programs, in build/
sh build.sh --install    # copy those programs to ~/.local/bin
```

Then `open build/Bowerbird.app`.

## Models

The model files are large and have their own terms, so they are not in this repository.

| For | Put here |
| --- | --- |
| Pictures and skies | `~/models/realvisxl-v5-lightning/RealVisXL_V5.0_Lightning_fp16.safetensors` with `clip_bpe.bin` beside it |
| Captions | `~/.local/share/omega-voice/whisper/` (Whisper tiny.en) |
| Speaking | `~/.local/share/omega-voice/kokoro/` (Kokoro-82M) |

`BOWERBIRD_MODELS` changes the first folder. `clip_bpe.bin` is the word table of the picture model in Omega's own format. This repository does not have a tool to make it yet.

A small Mac can ask a bigger computer to draw. Build and install Bowerbird there, make sure `ssh NAME` works without a password, and write that name into `~/.config/bowerbird/host` on the Mac. Your words and the picture travel over SSH and nowhere else.

## The bowerbird command

```sh
bowerbird picture NEW.png "what to draw" [WIDTHxHEIGHT] [SEED]
bowerbird captions CLIP NEW.srt
bowerbird listen RECORDING.wav
bowerbird say NEW.wav "One English sentence." [VOICE]
bowerbird check PICTURE.png
bowerbird-still assets PROJECT.omscene SKY.ppm 1280 800 > NEW.ppm
```

It never writes over a file. The same words, size and seed give the same picture. `check` proves that a picture is unchanged since the engine drew it. On a CPU a picture can have up to 1024 pixels on each side. Captions need `ffmpeg` on Linux and nothing extra on a Mac.

## Try the 3D editor

1. The app opens on **Coast**. Press **Space** to see the gulls, water and clouds move. Pick **Ember** or **Indigo**, or drag the sun.
2. Switch between **Studio**, **Ink**, **Neon** and **Blueprint**. Each style renders the current meshes.
3. Open **Deform** and add **Twist**, **Array** or **Helix** nodes. **Graph** edits their connections, mutes a node or picks the output.
4. Choose **Bind** for a rig, **Bones** to edit the chain and **Make 3D** for branching bones with three-axis rotation and offsets. **Pose IK** drags a bone tip in the viewport.
5. Choose **Mesh > Add cloth grid** and press **Space**. **Physics** sets self-contact, bend stiffness, mass and damping.
6. Choose **Create > New sky for the 3D scene**, or **Use a PNG as the sky** if you have one.

![Bones, graph, cloth and key editing](evidence/expanded/editors.jpg)

The [video and picture guide](VIDEO.md) covers the other two workspaces.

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

## Checks in a real window

The native check opens a real AppKit window on a Mac. Use a fresh home for every run. `BOWERBIRD_BACKGROUND=1` keeps the window transparent and behind others. `BOWERBIRD_CHECK_PANELS=1` also opens and cancels the file panels.

```sh
check_home=$(mktemp -d)
HOME="$check_home" BOWERBIRD_CHECK=1 BOWERBIRD_BACKGROUND=1 \
  "$PWD/build/Bowerbird.app/Contents/MacOS/Bowerbird"
```

Set `BLEND_FIXTURES` to a folder of uncompressed `.raw` Blender files to run the import tests. They expect the files listed in the [record](evidence/expanded/README.md).

## Where things are

| Folder | What it holds |
| --- | --- |
| `src/` | The app: 3D core, renderer, video, pictures, the Create menu and the Mac window |
| `engine/` | [Omega Diffusion](engine/README.md) and speech |
| `tools/` | The `bowerbird` command and the renderer with no window |
| `tests/`, `evidence/` | Tests, and the records of earlier runs |
| `assets/`, `examples/` | Bundled art and example projects |

[Working on the source](DEVELOPING.md) lists the rules the code relies on.

## Licenses and credits

My code is [MIT](LICENSE). The speech code is [Apache-2.0 with LLVM exceptions](engine/voice/LICENSE). `src/video_core.om` is ported from [OpenCut classic](https://github.com/OpenCut-app/opencut-classic), also MIT, with its [own notice](licenses/OpenCut-MIT.txt). The bundled panoramas and textures are CC0 from Poly Haven, ambientCG and the Blender community ([credits](assets/CREDITS.md)). See the [notice](NOTICE).

Bowerbird is independent. It is not affiliated with or endorsed by the Blender Foundation or OpenCut.
