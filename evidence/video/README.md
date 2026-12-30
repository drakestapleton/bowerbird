# Checks of the video and picture workspaces, December 30, 2026

These runs happened before the project was named Bowerbird. Commands, paths and logs show its old working name.

Verified on 2026-12-30 (UTC), macOS arm64, compiler SHA-256 `208cf56cb944294dccf4c901723fe13e2a54205a29ed314c304823205a0a4390`.

App: `candidate/video/OmegaBlender.app`, executable hash in `outputs.sha256`, sources in `source.sha256`.

| Check | Status | Evidence |
| --- | --- | --- |
| Build, core tests, ad hoc signature | PASS | `build.log` |
| OpenCut comparison, 1,464 operations | PASS | `build.log` |
| Full native check: 3D, animation, video, pictures, file panels | PASS, 760 actions | `app.log` |
| Linux arm64 and x86-64 compile of the cores | PASS, compiled only | `codegen.log` |
| Running those Linux programs | NOT_RUN | |
| PNG types: alpha, gray, indexed, 16-bit input | PASS | separate runs, logs not kept |
| Look and use of both workspaces in a visible window | PASS | by hand, see below |
| Sound heard by ear | NOT_RUN | the check measures the sound track only |

By hand: a throwaway copy that opens the test file at launch was used, because the file panel could not be driven. Text was added, replaced, dragged and centered. The clip was scrubbed, trimmed, split, played and paused. Choosing a file in the real panel was not done by hand. The native check opens the panel, confirms MP4 and PNG are allowed, and cancels it.

## Mutation checks

One fault was put into the source at a time.

- App: 10 of 10 caught. One, leaving a partial file after a blocked export, was missed at first. A blocked-export test was added and now catches it.
- Ported core: 18 of 29 caught. The 11 others are boundary changes that were judged, by reading, to make no practical difference.

## Fixed inputs

The clip and banner are not stored here. Their SHA-256 values were the same before and after all runs:

- `omega-comeback.mp4`: `7b7311960f03de1ce645f82a77206e1b29ac5d001d7825a24e1201ddc73ef529`
- `omega-x-banner-1500x500.png`: `f3027d6fcde18b488c61cea376de8996ca08009c4e90a9bdd9aea9bdb9260f1f`

Limits of the features are in `VIDEO.md`.
