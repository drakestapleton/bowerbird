# Working on the source

Omega needs constants and globals declared before use, so `build.sh` joins the files in a fixed order. Add a new file there.

## Contracts

- Insert geometry with `free_slot`, `create_object`, `store_mesh`, `remember_scene` and `rebuild`.
- `EMPTY` is a vacant object **kind**. `NO_SLOT` is a missing **index**. Slot 9 is valid. Enumerate `slot_count` and skip vacant kinds.
- Pools move when they grow. Do not hold pointers into them, and do not pass a growing pool through `libptr`. Native I/O copies bounded chunks.
- Bones use `RIG_STRIDE` words in memory. Saved versions before 15 use the first `BONE_WORDS`. Go through `rig_pos` and `bone_track`.
- The video and picture workspaces swap the window's content view. `V_OPEN` and `I_OPEN` say which one is up, and at most one is. Tags 256 to 270 belong to video, 280 to 297 to pictures and 300 to 304 to the Create menu.
- The app never draws a picture inside its own process. `studio_create.om` starts `Contents/Helpers/bowerbird`, reads its exit code and opens the result.
- A sky is a picture in `sky_pixels`. `take_sky` turns it into the panorama and the 256 by 128 light map. `own_sky_on` is true only while the lighting is Dusk's slot, so every other lighting ignores it. Projects do not store the sky.
- `studio_text`, `studio_sky`, `studio_art`, `studio_print` and `studio_view` build with no window. Keep AppKit calls in `studio_screen` and the files after it.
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

Build to a separate folder with `APP_OUT=/some/dir sh build.sh --app`. Never replace a running app.
