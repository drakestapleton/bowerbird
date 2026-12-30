# Checks of the first build, December 29, 2026

These runs happened before the project was named Bowerbird. Commands, paths and logs show its old working name.

Verified on 2026-12-29 (UTC). Job `ob-qa.SHVCaE`, Apple M2, macOS 26.6.2 (25G83), native `a64macos`. The local project has no Git revision. [Source, assets and executable hashes](source.sha256) identify the build.

## What ran

| Check | Result |
| --- | --- |
| `OMC_DIAGNOSTICS=1 sh build.sh --app` | PASS, exit 0. [Foundation 42/42 and studio tests](build.log), 15:36:03 to 15:36:04 UTC. |
| `OMEGA_BLENDER_CHECK=1 OMEGA_BLENDER_CHECK_PANELS=1` | PASS, exit 0. [Native application log](app.log), 15:36:14 to 15:37:20 UTC. Wall time 66.13 s, user 45.14 s, system 1.15 s. |
| Bundle | PASS, `plutil -lint` and [strict signature verification](signature.log). The [ZIP](../out/OmegaBlender-macOS-arm64.zip) was unpacked separately, verified with `codesign --verify --deep --strict`, and its executable matched with `cmp`. Ad hoc signature only. |
| Independent normal launch | PASS, `open -n` on the project bundle at 15:37:41 UTC. [AppKit visibility check](launch.log), empty stderr, process 5215 at verification. |

Compiler: `omc` v2.1.2, Apple Silicon SHA-256 `001c4f768805e6bb64504167681a13124c3a23cc93d394c02a223d2a214c0c38`, matched against `omc_macos_sha256` in the live Omega manifest. Application executable SHA-256 `9fe9291465c0d07d5766520b7be6f4d49c1d7a59546b7d25cc18aa5d7287288a`.

The app ran from `/` with `HOME` set to the job directory. The [test](../tests/check_app.om) reported `OMEGA_BLENDER_APP_CHECK PASS actions=162 render_ok=1`. The counter measures action callbacks. Mouse events went through `NSApplication`; scroll and key events went to the viewport responder. The test opened and cancelled the native project panels, then used isolated file paths for actual reads and writes. It did not approve files through the dialogs or exercise system-wide accessibility automation.

## Visual and file checks

![Coast, same view with Ink, Neon, Blueprint and Studio](four-styles.jpg)

The test captured the AppKit content view, compared sampled pixels across four styles and checked that switching back restored the Ink sample. Coast had seven editable objects, 1,544 vertices and 2,608 triangles. [Editing captures](editing.jpg) show the repositioned sun, rocket, vertex editing and resized wireframe. The JPEGs are resized snapshots. The PNG and GIF links below are direct application exports.

- [Coast](Coast.png) and [Rocket](Render.png): 1,440 × 900 RGB. [Neon cutout](Cutout.png): 1,440 × 900 RGBA. AppKit decoded a clear corner and opaque center. The independent [alpha histogram](alpha.log) shows 1,054,627 clear pixels, 1,395 partially covered pixels and 239,978 opaque pixels.
- [Animated Coast](Timeline.gif): ImageIO read back 24 frames. ImageMagick confirmed [24 distinct coalesced frames](gif-frames.log), 640 × 400, [0.10 seconds per frame with infinite looping](gif-settings.log). Cancellation produced no partial file and restored the playhead and transforms.
- Open [Sunset](../examples/Sunset.omscene) or [Neon](../examples/Neon.omscene) from **File > Open project**. The test reloaded the saved scenes and checked sky placement and size, or the Neon style and rendered sample.
- The uncompressed ambientCG Metal049A fixture was 1,109,588 bytes. The parser read version 402, `DNA1` and `ENDB`. This checks metadata only. A synthetic Blender 5.0 fixture and truncation tests also ran.
- [Test binary and fixture hashes](tests.sha256) and [output hashes](outputs.sha256) accompany the logs. From the project directory use `shasum -a 256 -c evidence/source.sha256` and `shasum -a 256 -c evidence/outputs.sha256`.

## Negative controls and limits

The studio test caught three isolated code mutations before the final build: moving the gull key from 60 to 90 exited 4, discarding style on reload exited 10, and zeroing sky settings on reload exited 16. The unmodified [studio suite](../tests/test_studio.om) passed, including rejection of malformed files, both prior project layouts and history wraparound.

`omega-inspector scan - --strict` returned CLEAN for the controller, bridge, UI, menus, art, print, example meshes, scene, project, file operations and studio/AppKit tests, each preceded by `om2`. [Viewport scan](view-inspector.json) **FAIL**, exit 5. The scanner reports reserved-word errors in typed structure signatures. A minimal `fn make_camera cam edit Camera to void` reproduced the complaint about `void`. The pinned compiler accepted the application and the native tests ran. Ripwire could not compare this standalone folder against a Git baseline or resolve the Omega symbol `next_picture`.

Linux ARM64 and x86-64 [ELF generation](elf.log) passed for the foundation and studio test programs. Linux execution, desktop ports beyond Apple Silicon and GPU rendering were **NOT_RUN**.
