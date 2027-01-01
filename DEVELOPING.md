# Working on the source

Omega needs constants and globals declared before use, so `build.sh` joins the files in a fixed order. Add a new file there.

## Contracts

- Insert geometry with `free_slot`, `create_object`, `store_mesh`, `remember_scene` and `rebuild`.
- `EMPTY` is a vacant object **kind**. `NO_SLOT` is a missing **index**. Slot 9 is valid. Enumerate `slot_count` and skip vacant kinds.
- Pools move when they grow. Do not hold pointers into them, and do not pass a growing pool through `libptr`. Native I/O copies bounded chunks.
- The shared files talk to the window only through `src/bridge.om`: named messages to numbered objects. `src/mac` passes them to AppKit. `src/linux` answers them itself in `kit_calls.om`. A message it does not know stops the app with its name, so run the window check after using a new one.
- An array is handed to the window with `at_NAME offset length`. `build.sh` writes these functions, an address on a Mac and an array number with an offset on Linux. The array must be a `global` of `uchar`.
- In `src/linux`, `N_setTitle_` is the number of the message `setTitle:`. `build.sh` collects the names, so using one is enough to declare it.
- Objects on Linux are freed by a sweep that runs only when the main loop is idle. Inside one action every object stays valid.
- Omega on ARM64 gives a function 16 registers and does not spill. Split a function that fails with error 12. Compile for both processors with `sh build.sh --codegen`.
- Bones use `RIG_STRIDE` words in memory. Saved versions before 15 use the first `BONE_WORDS`. Go through `rig_pos` and `bone_track`.
- The video and picture workspaces swap the window's content view. `V_OPEN` and `I_OPEN` say which one is up, and at most one is. Tags 256 to 270 belong to video, 280 to 297 to pictures, 300 to 319 to the Create menu and the film commands, and 320 to 326 to its camera moves. 340 and 341 open and save glTF models. 345 and 346 make music and sound effects.
- The app never draws a described picture or a film inside its own process. `studio_create.om` starts the `bowerbird` program in `helper_part`, reads its exit code and opens the result.
- `tools/camera_path.om` is in both `bowerbird`, which refuses mistakes, and `bowerbird-still`, which gets the same text as its last argument. A picture's camera comes from its number alone, because several programs draw every third or eighth picture. `lens_scale` is 0 for the app's own lens.
- `bowerbird-model` (`tools/model.om` and `src/gltf/`) reads and writes glTF for the command and for the File menu. It writes nothing until the whole model has been read. Check every number from a file before using it as a place, a size or a count.
- `bowerbird-music` (`tools/music.om` and `src/music/`) makes the music and the small sounds. `music_plan` lays out sections and chords, `music_tune` writes the tune, `music_band` says who plays what, `music_voices` holds the instruments, `music_bus` the room, `music_master` the loudness. It uses no recording. The same words give the same bytes on one kind of processor.
- What really sounded goes into the notes beside the music. `tests/test_music.om` shares no code with the program and looks for every written note in the WAV. A new instrument or a new way to play must pass it.
- `tools/sound_mix.om` holds `volume=` and `duck`. When neither is used, the words that `ffmpeg` gets must stay exactly as they were, or old records no longer check.
- Colors at the corners of a mesh are the vertex groups `Color red`, `Color green` and `Color blue`. An empty last group named `Smooth` or `Flat` sets the shading. `studio_look.om` finds them, so the project format did not change. `path_dye.om` takes the colors into the realistic look.
- `gltf_finish.om` decides which materials of a model become metal, glass or a lamp. A saved `.glb` names the finish and the quick look's shine in `extras`, which count only when Bowerbird wrote the file. `sh tests/break_materials.sh` shows that the tests of it can fail.
- A sky is a picture in `sky_pixels`. `take_sky` turns it into the panorama and the 256 by 128 light map. `own_sky_on` is true only while the lighting is Dusk's slot, so every other lighting ignores it. Projects do not store the sky.
- `studio_text`, `studio_sky`, `studio_art`, `studio_print` and `studio_view` build with no window. Keep window calls in `studio_screen` and the files after it.
- A film command calls `note_input` for every argument that names a file, `hash_inputs` once and `write_record` at the end. A new option that reads a file must call `note_input` too, or `check again` cannot find the file. Any other argument loses its folder in the record. The record's list of pictures and skies is `art_names`: keep it the same as what `load_art` reads.
- `x264` gives other bytes with another number of threads. The record keeps the number, and `BOWERBIRD_THREADS` hands it to the second run.
- The realistic look is in `src/path_*.om` and only `bowerbird-still` contains it. [docs/PATH.md](docs/PATH.md) explains it. On an NVIDIA GB10 the graphics chip draws it, from the same files: [docs/CHIP.md](docs/CHIP.md). `tools/look_words.om` reads its words for both programs. Tags 330 to 332 belong to its three materials in the Mesh menu, 350 to 369 to its patterns and to the Around menu. `src/studio_nature.om` keeps those in the project, which then is version 17. All other projects are written as before.
- `video_core.om` makes no host calls and compiles alone with `tests/test_video.om`. Keep the OpenCut notice with it.
- `and` and `or` evaluate both operands. Guard an index with an outer `if` before reading.
- A negative signed value converted to `ulong` traps. Use `bitcast ulong` to preserve bits.

## Exit codes of the bowerbird command

| Code | Meaning |
| --- | --- |
| 0 | Done |
| 2 | The request is not valid |
| 3 | The new file already exists, or its folder is missing |
| 21 | No picture model here and no other computer set |
| 22 | The other computer did not send a picture |
| 24 | The picture engine stopped |
| 30, 31, 32 | No readable sound, no speech found, no speech model |
| 40 | The 3D scene could not be drawn |
| 41 | `ffmpeg` is missing or stopped |
| 42 | A clip or picture could not be read |
| 43 | No captions in that file |
| 44 | The camera file could not be read, or a line in it has a mistake |
| 45 | No record beside the film, or it was changed or damaged |
| 46 | The film, or a file it was made from, is not the one in the record |
| 47 | Made again, the film is different |
| 48 | A realistic picture could not be drawn: not enough memory |
| 49 | A line in the file of words for `write` has a mistake. The message names it |
| 50 | The scene text cannot be built. The message names the line |
| 51 | No language model gave a scene that can be used, and the words name nothing that Bowerbird knows |
| 52 | There is no scene text beside that project, so it cannot be changed with words |
| 54 | Not a glTF model that can be read |
| 55 | The model needs something Bowerbird does not have |
| 56 | The file of moments for the music has a mistake. The message names the line |
| 61, 62, 63 | Only between `bowerbird-still` and `bowerbird`: the pictures are there, but the processor drew them because there is no graphics chip, the scene is too large for it, or it was full or stopped |
| 70 to 72 | The system refused a program or a temporary file |

## Project versions

The writer picks the lowest version that preserves the scene. Older readers reject newer files.

| Version | Adds |
| --- | --- |
| 3 | Growing scenes, effects |
| 4 | Framing, bone chains, names, custom materials |
| 5 | Mass, damping, Z velocity |
| 6 | Shape keys |
| 7 | Painted weights, cloth |
| 8 | Per-axis transforms |
| 9 | Animated node amounts |
| 10 | Named vertex groups |
| 11 | 3D armatures |
| 12 | Nodes 25 to 32, cloth self-contact |
| 13 | Interpolation modes |
| 14 | Graph output, muted nodes, cloth bending |
| 15 | Bone offsets |
| 16 | Metal, glass and glow |

Build to a separate folder with `APP_OUT=/some/dir sh build.sh --app`. Never replace a running app.
