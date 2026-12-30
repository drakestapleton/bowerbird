<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Drake Stapleton <drake@aienos.com> -->
# Omega Diffusion, the engine inside Bowerbird

This folder draws the pictures, hears the speech and speaks the sentences. Everything here is written in Omega and compiles with `omc` alone. The history came with it from my omega-mv repository.

`programs.sh` builds the programs that Bowerbird uses. The app starts them from its **Create** menu, and the `bowerbird` command starts them in a terminal.

| Program | Work | Where it builds |
| --- | --- | --- |
| `bowerbird-paint` | Draws an SDXL picture on the CPU | Linux ARM64, Linux x86-64, Apple Silicon |
| `bowerbird-paint-gb10` | Draws the same way on an NVIDIA GB10, with no CUDA | Linux ARM64 |
| `bowerbird-listen` | Turns English speech into text (Whisper tiny.en) | all three |
| `bowerbird-speak` | Turns an English sentence into speech (Kokoro-82M) | all three |

Set `BOWERBIRD_ENGINE=gpu` to let the `bowerbird` command use the GB10 program. It needs the GPU to itself.

## What was changed for Bowerbird

- `mac/shared_memory.om` gives the picture engine shared memory on a Mac, so the same source compiles for Apple Silicon.
- The engine stops at the next step when the program that asked for the picture is gone.
- The engine no longer pins itself to fixed cores when it may not use all 20 cores of a Grace processor.

## Also in this folder, not yet in the app

- Style files: LoRA, DoRA, LoHa and LoKr (`src/lora.om`, `gpu/lora_gb10.om`).
- Video with sound from words on a GB10, with LTX-2.3 and Gemma 3 (`gpu/omega_av_worker_gb10.om`).
- OMAV01, a lossless video format with a tool to check, join and edit it ([format](docs/OMAV01.md)).

## Checks

```sh
sh engine/build-standalone.sh --check --offline-only
```

This builds every engine program and test, then runs the ones that need no GPU and no model. It passed on December 30, 2026 on a DGX Spark. It covers the sampler, WAV and MP4 writing, OMAV01, and a static audit of the GPU code. The GPU programs were compiled for this repository and not run from it.

## Speed

I measured these for the same engine in omega-mv in December 2026, on a DGX Spark with SDXL Turbo at 512x512 and 4 steps. They were not measured again here.

| Machine part | Time |
| --- | --- |
| Grace CPU, 19 processes | 34.8 to 36.3 s |
| Blackwell GB10 GPU | 1.62 to 1.66 s |

## Licenses

The picture and video code is MIT. The speech code in `voice/` is Apache-2.0 with LLVM exceptions, with its own [license](voice/LICENSE) and [notice](voice/NOTICE). Model files are not in this repository and have their own terms.
