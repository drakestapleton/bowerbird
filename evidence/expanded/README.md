# Checks of the expanded build, December 29, 2026

These runs happened before the project was named Bowerbird. Commands, paths and logs show its old working name.

Verified on 2026-12-29 (UTC). Job `ob-expand.KooNzV`, builds `ten` and `portable`. Apple M2, 8 GB, macOS 26.6.2 (25G83), native `a64macos`. Compiler `omc` v2.1.2, SHA-256 `001c4f768805e6bb64504167681a13124c3a23cc93d394c02a223d2a214c0c38`. The project was put in Git after this run. [Source hashes](source.sha256) and [output hashes](outputs.sha256) identify the build.

The packaged app is the exact bundle that ran the native check. Executable SHA-256 `72302db2ae72a9b913c73946759118f2c4ed2d0a7f38fb9d15a669caba16bde5`.

## Results

`$JOB` is the job directory and `$FIXTURES` holds the [20 Blender fixtures](fixtures.sha256).

| Check | Result |
| --- | --- |
| `env TMPDIR=$JOB/ten APP_OUT=$JOB/ten/app BLEND_FIXTURES=$FIXTURES OMC_DIAGNOSTICS=1 sh build.sh --app` | PASS, exit 0, finished 17:41:12. Foundation 42/42, studio suite, 20 fixtures, signed bundle. [Log](build.log) |
| `env HOME=$JOB/final OMEGA_BLENDER_CHECK=1 OMEGA_BLENDER_BACKGROUND=1 $JOB/ten/app/OmegaBlender.app/Contents/MacOS/OmegaBlender` | PASS, exit 0, finished 17:44:35. `actions=836 render_ok=1`, 195.86 s wall time with other builds running. [Log](app.log) |
| `codesign --verify --deep --strict` on the bundle and the extracted ZIP | PASS. The extracted ZIP matches the tested bundle under `diff -r`. Ad hoc signature, not notarized. |
| `open -n -g -j candidate/expanded/OmegaBlender.app` | PASS. The process stayed alive and registered with Launch Services, then was stopped after four seconds. |
| `usdchecker` on static, animated and cloth exports, then `usdcat -l` | PASS, exit 0. `usdchecker` also printed a USD library registration message about `connectableAPIBehavior.cpp`. |
| `env TMPDIR=$JOB/portable OMC_DIAGNOSTICS=1 sh build.sh --codegen` | PASS, six Linux ARM64 and x86-64 executables [generated](codegen.log). Execution **NOT_RUN**. |
| `omega-inspector scan - --strict`, each file preceded by `om2` | **FAIL** for 25 of 48 files, exit 5. CLEAN for 23. [Per-file results](scans.log) |

The scanner reports reserved-word errors on typed structure parameters. Replacing `basis view Mat4` with `basis view f64 16` in one function changed its result to CLEAN. That explains one class of report. Not every failing file has been diagnosed. The pinned compiler accepts all of them.

## Mutation controls

Each mutation ran in an isolated copy. The suite caught all five, and passed again after each restore.

| Mutation | Exit |
| --- | --- |
| Ignore cloth bend stiffness | 56 |
| Allow retiming onto an occupied frame | 26 |
| Skip the parent inverse in animated hierarchies | 216 |
| Ignore the chosen graph output | 64 |
| Ignore bone offsets | 77 |

## Captures

![Imported armature, graph output, cloth bending and key editing](editors.jpg)

The app captured its own content view. The armature comes from Blender's `rotation_mode_conversion.blend` test file.

## Limits

- The final native run used a background window and omitted `OMEGA_BLENDER_CHECK_PANELS=1`. File round trips used test paths. No file was chosen and confirmed through a native dialog.
- The test sends AppKit events inside the process. A person has not driven this build with a mouse, and system-wide accessibility automation was unavailable.
- No Blender executable was available. Import checks compare against upstream fixture data and reference values, not a live Blender session.
- Modifier fixtures check base geometry only. Active modifiers are not evaluated, except for a supported armature binding.
- GPU rendering, Intel Macs, Linux desktop and Windows were **NOT_RUN**. The app targets Apple Silicon.
- The project has not been published or reviewed.
