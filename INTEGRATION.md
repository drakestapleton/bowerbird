# Graphite integration handoff

Updated 2026-12-29. This editor lives in `omecode/omega-blender`. A separate worktree has a different, older snapshot in `graphite-studio/omega`. Nothing has been merged between them. Keep their changes separate until someone reconciles them deliberately.

The pre-expansion baseline is the first Git commit, identified by `evidence/source.sha256`. In the original working folder its package is in `out/`. Do not replace it. The expanded build goes to `candidate/expanded/`, identified by `evidence/expanded/source.sha256`. The build with the video and picture workspaces goes to `candidate/video/`, identified by `evidence/video/source.sha256`. Git ignores these folders.

## Take these files together

Object storage, evaluated mesh buffers, the outliner, undo, animation, menus, import and project I/O changed as one unit. Copying individual files from this tree into the older snapshot will not work. Use the concatenation order in `studio_units` and the `--app` section of `build.sh`, because Omega needs constants and globals declared before use.

## Contracts

- Insert geometry with `free_slot`, `create_object`, `store_mesh`, `remember_scene` and `rebuild`.
- `EMPTY` is a vacant object **kind**. `NO_SLOT` is a missing **index**. Slot 9 is valid. Enumerate `slot_count` and skip vacant kinds.
- Pools move when they grow. Do not hold pointers into them, and do not pass a growing pool through `libptr`. Native I/O copies bounded chunks.
- Bones use `RIG_STRIDE` words in memory. Saved versions before 15 use the first `BONE_WORDS`. Go through `rig_pos` and `bone_track`.
- The video and picture workspaces swap the window's content view. `V_OPEN` and `I_OPEN` say which one is up, and at most one is. Tags 256 to 270 belong to video and 280 to 297 to pictures.
- `video_core.om` makes no host calls and compiles alone with `tests/test_video.om`. Keep the OpenCut notice with it.
- `and` and `or` evaluate both operands. Guard an index with an outer `if` before reading.
- A negative signed value converted to `ulong` traps. Use `bitcast ulong` to preserve bits.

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

Build to a separate directory with `APP_OUT=/some/dir sh build.sh --app`. Never replace a running bundle. See the [verification record](evidence/expanded/README.md) for tested behavior and limits.
