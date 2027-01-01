# Bowerbird

Bowerbirds collect bright things and build a stage out of them. Bowerbird is my studio for making 3D scenes, animation, films, pictures and captions, with Omega Diffusion built in to draw what you describe. It runs in a window on Linux, on ARM64 and x86-64, and there is a Mac version.

![Bowerbird on Linux: the Coast scene in the Ink style, with its tools](docs/window.jpg)

![A satin bowerbird with blue beads, drawn by Bowerbird on a CPU](docs/bird.jpg)

I drew this with Bowerbird on December 30, 2026, on a CPU with no graphics card, in 4 minutes 9 seconds on ten cores:

```sh
bowerbird picture bird.png "a satin bowerbird beside its bower of twigs decorated with blue bottle caps and flowers, forest floor, soft morning light, photograph" 512x512 11
```

Everything is written in [Omega](https://omegese.com). On Linux that includes the window itself: the menus, buttons, letters, file panels and pictures are drawn by Omega code that talks to the display directly, with no toolkit. There is no Python, no CUDA and no web service. I use artificial intelligence in my work on it.

## A few words make a scene

![A brick house at sunset with mist in the grass, a pond that mirrors it, a duck, and a small orange creature looking at the duck](docs/words.jpg)

These eight lines are the whole scene:

```
time sunset
grass meadow
mist low
pond surface=water
duck on=pond
pip right=pond mood=happy look=duck
house behind=pond surface=brick
tree left=house
```

```sh
bowerbird build pond.omscene pond.txt
bowerbird-still assets pond.omscene - 1600 900 light=real samples=256 > pond.ppm
```

On January 1, 2027 the graphics chip of a DGX Spark drew it in 11 seconds. The result is an ordinary project: open it in the window and move anything. [All the words](FILMS.md#write-a-3d-scene-down)

With a language model on your own computer you can also say it in your own words: `bowerbird scene NEW.omscene "a duck in a pond at sunset"`. I tested that on December 31, 2026 with 12 descriptions it had not seen and a 9B model. All 12 became scenes, and 58 of the 72 details I had listed were right. Falling rain and snow cannot be shown yet, and it says so.

![Four moments of a film: a creature beside a lamp at night, the words that make its world, that world in evening light, and all of it inside a glass globe](docs/showcase.jpg)

These are four moments of a 48 second film. The pictures, movement, voice, music, small sounds, captions and the words on the screen were all made with Bowerbird. [How to make a film](FILMS.md)

## What it does

| Part | What you can do |
| --- | --- |
| **3D** | Build, bend, rig and animate meshes. Cloth, falling bodies, a node graph, four render styles and a [realistic look](#the-realistic-look) with grass, water, mist, glass and metal. Open and save glTF models. Export PNG, GIF, OBJ and USD. |
| **Film** | Turn a 3D scene into a film, move the camera along a path, fade between shots, cut and trim an MP4 without losing quality, join clips and pictures, add a voice, put captions on the picture. Every film gets a record that says how to make it again. [How to make a film](FILMS.md) |
| **Pictures** | Put text on a PNG. |
| **Create** | Describe a picture and get it. Describe a sky and it lights your 3D scene. Describe a 3D scene and get one that you can edit, with characters that show how they feel ([how](FILMS.md#write-a-3d-scene-down)). Have words read aloud. Get [music](FILMS.md#make-music) in eight moods and 28 small sounds, with no recordings in them. Get captions from the speech in a video. |

![A sunrise lake drawn from words, then the same lake behind and on a 3D rocket](docs/sky-scene.jpg)

On the left is what the engine drew for "sunrise over misty mountains and a calm lake". On the right is a 3D scene that uses it as its sky and its light. Look at the rocket's window.

![Six example projects](docs/examples.jpg)

These are six of the [example projects](examples), rendered by `bowerbird-still` with no window.

## What works and what I have not checked

| Part | State |
| --- | --- |
| 3D, animation, project files, video cutting rules | Tests pass on Linux ARM64 and passed on an Apple M2 |
| The Mac app before the Create menu | Passed its full window check on an Apple M2 on December 30, 2026 ([record](evidence/video/README.md)) |
| The app on Linux x86-64, window and menus | Passed its full window check on December 30, 2026, on a virtual screen, and I used the menus with a mouse there |
| The app on Linux ARM64 | Every check in a real window passed on a DGX Spark on December 30, 2026. The window is the same picture there and on x86-64, pixel for pixel |
| Film commands | Tests pass on Linux x86-64 and on a DGX Spark, where I made a finished film with them |
| Music and small sounds | Measured on a DGX Spark on December 31, 2026: every written note is in the sound. **Nobody has listened to them yet** |
| The Mac app with the Create menu | **Compiled, not run yet** |
| Drawing on a CPU, skies, speech, listening, captions | Run on a DGX Spark (Linux ARM64) on December 30, 2026 |
| The same programs on a Mac and on Linux x86-64 | Compiled, not run yet |
| 3D scenes on Linux x86-64 | Work with Omega 2.1.5. **Older compilers build a program that fails its tests** |
| The realistic look on the GB10 graphics chip | Run on a DGX Spark on January 1, 2027. Tests compare its pictures with those of the processor |
| The realistic look on a Mac and on Linux x86-64 | The processor draws it there. Compiled, not run yet |
| Pictures from words on the GB10 graphics chip | Compiled here. It ran in my omega-mv repository, not from this one |

The Mac app is signed only for local use and Apple has not notarized it. It has no autosave. Projects do not store a described sky, so keep the PNG.

## Build it

You need the [Omega compiler](https://omegese.com/CURRENT.tsv) at `~/.local/bin/omc`, or set `OMC`.

```sh
sh build.sh              # tests, no window and no model needed
sh build.sh --app        # tests, then build/Bowerbird/ on Linux or build/Bowerbird.app on an Apple Silicon Mac
sh build.sh --engine     # the bowerbird command and its programs, in build/
sh build.sh --install    # copy those programs to ~/.local/bin
```

On Linux, run `build/Bowerbird/Bowerbird`. The folder can be moved anywhere. It needs an X11 display, or XWayland, and `ffmpeg` for films. `BOWERBIRD_SCALE=2` makes everything twice as large for a sharp screen. On a Mac, `open build/Bowerbird.app`.

On x86-64 the build uses the multiply-add instruction when the computer has it. The pictures are the same to the last byte and draw about four times faster.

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
bowerbird say NEW.wav "English text." [VOICE]
bowerbird shot PROJECT.omscene NEW.mp4 WIDTHxHEIGHT [seconds=4] [turn=20 | camera=FILE | camera=MOVE] [zoom=100]
bowerbird shot PROJECT.omscene NEW.mp4 WIDTHxHEIGHT light=real [samples=64] [aperture=0] [focus=100] [blur=50] [sky=100] [bright=100] [floor=off]
bowerbird film NEW.mp4 WIDTHxHEIGHT|same PART [fade=0.5] PART... [sound=VOICE.wav@STARTS [volume=100] [duck]]...
bowerbird music NEW.wav [seconds=45] [mood=warm] [tempo=BEATS] [seed=1] [beats=FILE]
bowerbird sound NEW.wav KIND [seconds=2]
bowerbird titles CLIP.mp4 WORDS.srt NEW.mp4
bowerbird write CLIP.mp4 WORDS.txt NEW.mp4
bowerbird open MODEL.glb NEW.omscene [size=METRES] [animation=NAME] [start=SECONDS] [detail=TRIANGLES]
bowerbird export PROJECT.omscene NEW.glb
bowerbird scene NEW.omscene "what is in it"
bowerbird scene OLD.omscene NEW.omscene "what to change"
bowerbird build NEW.omscene SCENE.txt
bowerbird things
bowerbird check PICTURE.png
bowerbird check FILM.mp4 [again] [FOLDER]...
bowerbird-still assets PROJECT.omscene SKY.ppm 1280 800 > NEW.ppm
bowerbird-still assets PROJECT.omscene - 1280 800 light=real > NEW.ppm
```

It never writes over a file. The same words, size and seed give the same picture. `check` proves that a picture is unchanged since the engine drew it. For a film it reads the record beside it, and `again` makes the film once more and compares. [Fades and records](FILMS.md) On a CPU a picture can have up to 1024 pixels on each side. Captions need `ffmpeg` on Linux and nothing extra on a Mac.

## The realistic look

![Chess pieces of glass and brass around a glowing pawn, and a table with a candle, fruit and wine at dusk](docs/light.jpg)

Add `light=real` to `bowerbird shot` and the same project is drawn with real light: soft shadows, color that passes from one thing to the next, glass that bends what is behind it, polished metal and lamps. Scenes can have real grass that moves in the wind, water with rings and wakes, mist, a sunlit room, and surfaces such as wood, brick, stone and snow. It takes much longer than the quick look. On a DGX Spark the graphics chip draws it, and no CUDA is involved ([how](docs/CHIP.md)). Everywhere else the processor does. [FILMS.md](FILMS.md#the-realistic-look) has the words that go with it.

## Try the 3D editor

1. The app opens on **Coast**. Press **Space** to see the gulls, water and clouds move. Pick **Ember** or **Indigo**, or drag the sun.
2. Switch between **Studio**, **Ink**, **Neon** and **Blueprint**. Each style renders the current meshes.
3. Open **Deform** and add **Twist**, **Array** or **Helix** nodes. **Graph** edits their connections, mutes a node or picks the output.
4. Choose **Bind** for a rig, **Bones** to edit the chain and **Make 3D** for branching bones with three-axis rotation and offsets. **Pose IK** drags a bone tip in the viewport.
5. Choose **Mesh > Make it clear glass**, **Make it metal** or **Make it glow** for the selected object. A shot with `light=real` shows it. The window draws it in its plain color.
6. Choose **Mesh > Add cloth grid** and press **Space**. **Physics** sets self-contact, bend stiffness, mass and damping.
7. Choose **Create > New sky for the 3D scene**, or **Use a PNG as the sky** if you have one.

![Bones, graph, cloth and key editing](evidence/expanded/editors.jpg)

The [video and picture guide](VIDEO.md) covers the other two workspaces.

## Controls

On Linux, use Ctrl where this says Command.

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

- **Projects**: `.omscene` uses the lowest format version that preserves the scene, from `OMSCN002` through `OMSCN017`. The reader also accepts both `OMSCN001` layouts and checks the whole file before replacing the document. The original editor cannot open version 3 or later. There is no autosave or unsaved-changes prompt.
- **Meshes**: import OBJ or binary STL, up to 16 MiB. Export the selected mesh, or the visible scene as OBJ.
- **glTF**: open `.glb` and `.gltf`, and save the visible scene as `.glb`. See [glTF models](#gltf-models).
- **USD**: export the visible scene as `.usda`, static or with 121 animated samples.
- **Images**: PNG with a 1,440-pixel long edge, with an optional transparent background. GIF exports 24 frames.

## glTF models

**File > Open glTF model** and `bowerbird open` make a project from a `.glb` or `.gltf` file. **File > Export visible scene as glTF** and `bowerbird export` go the other way. Opening a model replaces the scene, and Undo brings it back.

| Area | Opened | Not kept |
| --- | --- | --- |
| Shapes | All triangle kinds, quantized and sparse data, normals, morph targets | Points and lines. Parts over 40,000 triangles are made simpler unless you add `detail=0` |
| Color | Base color and vertex colors. A picture on a model becomes one color at each corner, so small print on a large flat side blurs | The pictures themselves, normal maps |
| Surface | Metal, clear glass and lamps, for [the realistic look](FILMS.md#the-realistic-look). For the quick look, metal and roughness together become the one Reflection number | How much glass bends light and how thick it is, lacquer, cloth sheen. Which places of a part are metal, clear or bright, when a picture says so. Cut-out parts lose their clear triangles |
| Movement | Moving parts, bones and shapes, in steps, straight lines or curves | Bowerbird has 4 seconds. A longer animation plays faster to fit, and `bowerbird open` says so. `start=2` takes 4 seconds from there at the real speed |
| Other | | Cameras, lights, `EXT_mesh_gpu_instancing`. Files packed with Draco or Meshopt are refused by name |

A file is saved with its materials, normals, bones, shape keys and 4 seconds of movement. Cloth, node graphs and simple bend bones are saved in the shape that they have on the current frame. The reflection number is saved as metal and roughness, so other programs show it a little differently. Metal, glass and lamps are saved so that other programs show them too, and they come back as they were. Both sides of a surface are always drawn, also where a file asks for one.

Each part of a model is one thing. The first line that fits counts:

| It becomes | When the file says | How much |
| --- | --- | --- |
| A lamp | Its light is 0.5 or more: the strongest of `emissiveFactor`, times `emissiveStrength` | The strength, at most 100. The part takes the color of its light |
| Metal | `metallicFactor` is 0.5 or more. A picture of the metal counts with its average | Polished at roughness 0, fully dull at 0.7 and above |
| Glass | `transmissionFactor` is 0.5 or more | Clear at roughness 0, fully frosted at 0.6 and above. The part has one color, with that of thick glass in it |
| An ordinary color | Everything else. Weak light, and light from a picture, is added to the color | |

A mesh without any material stays an ordinary color. A file with a number outside its range, such as a `metallicFactor` of 1.4, is refused and the number is named.

On December 31, 2026, on a DGX Spark, 49 sample files from [Khronos](https://github.com/KhronosGroup/glTF-Sample-Assets) opened. Everything saved from them passed the Khronos glTF validator with no errors or warnings. 2,400 damaged files were opened or refused, and none stopped the program with a fault. On a Mac this part is compiled, not run yet.

## Blender compatibility

**File > Import meshes from .blend** and the two armature commands read little-endian files up to 16 MiB after decompression. Import replaces the current document and can be undone.

| Area | Imported | Not supported |
| --- | --- | --- |
| Meshes | Geometry, first material color, vertex groups, relative shape keys | Modifier evaluation, node materials, textures, curves and other object types |
| Objects | Parent hierarchies, flattened to world transforms, including animated parents | Constraints, drivers, animated shear or reflection |
| Armatures | Rest bones, a single vertex-group armature modifier, bone rotation, location on unconnected bones | Bone scale, connected-bone location, bone constraints, inverse kinematics settings |
| Actions | Legacy actions and slotted actions with one layer and strip | NLA, multiple layers or strips, F-curve modifiers |

The app cannot write `.blend` files, run Blender add-ons, render with Cycles or EEVEE, or evaluate Blender's Geometry Nodes, fluids, particles or full physics. On Linux, Omega code unpacks both kinds of compressed file. On a Mac, gzip files use the system zlib, and Zstandard files, the default for compressed Blender 3.0 and later, need an existing Homebrew `zstd` at `/opt/homebrew/opt/zstd`.

## Checks in a real window

The app can check itself in its own window. It clicks, types and drags through every part, and reads its files back. Use a fresh home for every run. `BOWERBIRD_CHECK_PANELS=1` also opens and cancels the file panels. On a Mac, `BOWERBIRD_BACKGROUND=1` keeps the window transparent and behind others.

```sh
# Linux: makes its own test clip and picture, then runs the four parts side by side on virtual screens
sh tests/window.sh

# Mac
check_home=$(mktemp -d)
HOME="$check_home" BOWERBIRD_CHECK=1 BOWERBIRD_BACKGROUND=1 \
  "$PWD/build/Bowerbird.app/Contents/MacOS/Bowerbird"
```

On a Mac the video part needs a clip of at least 20 seconds with sound at `$HOME/bowerbird-out/clip.mp4`, the picture part a PNG at `$HOME/bowerbird-out/banner.png`. They say NOT_RUN without them. `BOWERBIRD_CHECK_A=1`, `_B`, `_C` or `_D` runs one quarter of it.

Set `BLEND_FIXTURES` to a folder of uncompressed `.raw` Blender files to run the import tests. They expect the files listed in the [record](evidence/expanded/README.md).

## Where things are

| Folder | What it holds |
| --- | --- |
| `src/` | The app: 3D core, renderer, video, pictures and the Create menu |
| `src/linux/`, `src/mac/` | The window on each system |
| `src/film/` | Reading and writing MP4 files |
| `engine/` | [Omega Diffusion](engine/README.md) and speech |
| `tools/` | The `bowerbird` command, the film tools and the renderer with no window |
| `tests/`, `evidence/` | Tests, and the records of earlier runs |
| `assets/`, `examples/` | Bundled art and example projects |

[Working on the source](DEVELOPING.md) lists the rules the code relies on.

## Licenses and credits

My code is [MIT](LICENSE). The speech code is [Apache-2.0 with LLVM exceptions](engine/voice/LICENSE). `src/video_core.om` is ported from [OpenCut classic](https://github.com/OpenCut-app/opencut-classic), also MIT, with its [own notice](licenses/OpenCut-MIT.txt). The letters on Linux are Liberation Sans, under the [SIL Open Font License](licenses/Liberation-OFL.txt). The bundled panoramas and textures are CC0 from Poly Haven, ambientCG and the Blender community ([credits](assets/CREDITS.md)). See the [notice](NOTICE).

Bowerbird is independent. It is not affiliated with or endorsed by the Blender Foundation or OpenCut.
