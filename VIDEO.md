# Video and picture workspaces

Bowerbird opens an MP4 or a PNG in place of the 3D view. The scene stays in memory and returns unchanged with **3D scene**.

## What is a port and what is a wrapper

| Part | Origin |
| --- | --- |
| `src/video_core.om` | **Omega port** of part of the [OpenCut classic](https://github.com/OpenCut-app/opencut-classic) editing core, commit `cf5e79e919144200294fb9fed22a222592a0aeea`. MIT, copyright 2025-2026 OpenCut. [License text](licenses/OpenCut-MIT.txt) |
| `src/studio_video.om` | **Native wrapper**, not OpenCut code. On a Mac, Apple's AVFoundation decodes, plays and writes the video. On Linux, `ffmpeg` decodes and plays it, and `bowerbird-film` writes the cut. |
| `src/studio_image.om` | **Native wrapper**, not OpenCut code. On a Mac, AppKit and CoreGraphics draw the text and write the PNG. On Linux, Omega code does both. |

The newer [OpenCut editor](https://github.com/OpenCut-app/editor) repository was checked at commit `e668010778568641babef2cc40be4703ae6916d6`. Its rewrite had no editing core to port yet.

## Ported from OpenCut classic

| Upstream source | Omega |
| --- | --- |
| `rust/crates/time`: frame rates, media time, timecode | 120,000 ticks per second, frame rounding, `HH:MM:SS:FF` format and parsing, last frame, seek limits |
| `split-elements`, `delete-elements` | Split keeping both, left or right parts, delete |
| `ripple/diff`, `ripple/shift` | Interval subtraction, closing the gap after a change |
| `group-resize/compute-resize` | Limits for one clip's edge |
| `snapping/resolve` | Nearest clip boundary within reach |
| `core/managers/commands` | Undo and redo |

`tests/opencut_vectors.txt` holds 1,464 operations and the results that OpenCut's own TypeScript gave. `tests/test_video.om` replays them against the port. `evidence/video/opencut-oracle.mjs` regenerates the file. It stubs the editor shell, ids, animation data, audio stretching and the Rust frame rounding. The Rust time code was checked against values from upstream's unit tests, not by running it.

### Differences

- Undo stores the state after each edit in a log of 64 states. Upstream keeps commands.
- Dragging a clip's edge moves the later clips along. Upstream resizes against fixed neighbors.
- One track of at most 256 clips.
- Rates that do not divide the 120,000 clock are edited on a 30 fps grid. The export still copies the original frames.

### Not ported

OpenCut has much more than this slice: several tracks and media files, moving and copying clips, speed changes, text, stickers, subtitles, effects, transitions, masks, keyframes, the compositor, audio mixing, project files and its web interface.

## Edit a video

On Linux, use Ctrl where this says Command. To join clips, film a 3D scene or add captions to the picture, see [Make a film](FILMS.md).

1. Choose **File > Open project, MP4 or PNG** or **Video > Open MP4 video** (Command+Shift+O).
2. **Space** plays with sound. Drag the slider or the timeline to scrub with sound. The arrow keys step by one frame. Type a time and press Return to go there.
3. **S** splits at the playhead. **Q** removes the clip's frames before the playhead and **W** the frames after it. Drag a selected clip's edges to trim. **Delete** removes the clip and closes the gap.
4. **Export MP4** (Command+E) writes a new file.

The export copies the compressed video and sound without encoding them again, so quality does not change. The new file is written beside the target under a hidden name, checked, then moved into place. The app refuses the original file as a target, also through a link or different letter case.

### Limits

- Video edits are not saved in a project. Leaving with edits that are not exported asks once. Closing the window does not ask.
- Subtitles, chapters and time code tracks are left out.
- A trimmed MP4 can still hold hidden frames before a cut, back to the previous key frame. Players skip them. Do not rely on a trim to remove private footage.
- Only formats that the system can play and copy into an MP4 work. Protected video is refused.
- On Linux, playing needs `ffmpeg`, and sound goes to PulseAudio, PipeWire or ALSA.

### Captions from the sound

**Create > Captions for the open video** listens to the original file and writes an `.srt` next to it, with the same name. It never replaces a file. The times belong to the original video, not to your cut. It hears English only and makes mistakes, so read the captions before you use them.

## Put text on a picture

1. Choose **File > Open project, MP4 or PNG** or **Image > Open PNG** (Command+Shift+P).
2. Choose **Add text** and type.
3. Drag the text, use the arrow keys (Shift for 10 pixels), type X and Y, or center it. Set the size with the slider or in pixels. Set the color with the color well or six hex digits. **Bold** switches the weight.
4. **Export PNG** (Command+Shift+E) writes a new file with the original pixel size.

Preview and export use the same drawing function. The app refuses the original file as a target.

### Limits

- PNG only, at most 40 megapixels. At most 32 texts of 255 bytes each and 48 undo states.
- One typeface, regular or bold: the system font on a Mac, Liberation Sans on Linux. No rotation, outline, shadow or alignment inside a text.
- The text cannot be edited again after export and is not saved in a project. Keep the original PNG. Leaving with text that is not exported asks once. Closing the window does not ask.
- The export has 8 bits per channel. Gray and indexed PNG files become RGB. Half-transparent pixels can change by a rounding step.
- On Linux a letter that Liberation Sans does not have, such as an emoji, is left blank.
- PNG text notes and other metadata are not copied, except the resolution.
