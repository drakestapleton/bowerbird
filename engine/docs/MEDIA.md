<!-- SPDX-License-Identifier: MIT -->
<!-- Copyright (c) 2026 Drake Stapleton <drake@aienos.com> -->
# Generate media on a DGX Spark

`omega-media` runs local workers on Linux AArch64. It passes the prompt as data and creates a fresh private output directory. Give the executable a relative or absolute path so it can find its sibling programs. Each render needs a new directory with an existing parent. A failed render can leave partial output there for diagnosis.

## Build and check

From the repository root, use the current qualified compiler and a matching installation of Omega Inspector.

```sh
make -f apps/omega-diffusion/media.mk
make -f apps/omega-diffusion/media.mk check
m="$PWD/build/omega-diffusion/omega-media"
```

`check` runs host controls only. Once the local voice packs, dictionary and recognition files are present, run `make -f apps/omega-diffusion/media.mk check-voice` for two spoken sentences and their transcriptions. The check prints a directory containing the recordings.

## Speak and transcribe on the CPU

```sh
"$m" voices
"$m" voice greeting "Good morning. Omega is ready."
"$m" voice narration "The river runs through the forest." bm_george
"$m" listen narration/voice.wav
```

Speech uses Kokoro v1.0 and defaults to Heart. Use one short English sentence with letters, spaces and ordinary punctuation (`.,!?`). Spell out numbers. The speaker writes 24 kHz mono PCM. Very long input or predicted duration outside the decoder's frame storage returns 7. Split long scripts into sentences. The dictionary handles common English words. Names and uncommon spellings can sound different from the intended pronunciation.

The local Whisper tiny.en reader accepts short mono or stereo RIFF WAV files in PCM16 or float32. The input has to fit its 4 MiB buffer and its 30-second analysis window. Verify names, numbers and wording by ear as well.

## Generate on the GPU

Use the current Realizer reservation and an exclusive Spark window. The command checks the window environment to catch accidental launches. Reservation and release stay with the Spark operator's existing tools. Run one job at a time inside that window. For a repeatable set of all three jobs, use `spark-window run make -f apps/omega-diffusion/media.mk check-gpu` after building.

```sh
spark-window run "$m" image wildlife "A kingfisher on a mossy branch above a forest stream." 707
spark-window run "$m" sound weather "Heavy rain drumming on a metal roof. No speech or music." 708
spark-window run "$m" video fruit "A red strawberry falls into a clear tank of water. A splash and bubbles." 709
```

| Command | Local model | Files |
| --- | --- | --- |
| image | RealVisXL V5 Lightning | `image.png` at 1024 × 768 |
| sound | LTX-2.3 in audio mode | `sound.wav` in 48 kHz stereo |
| video | LTX-2.3 in joint mode | `clip.mp4` with stereo audio, `clip.wav` and `clip.omav` |
| voice | Kokoro-82M | `voice.wav` |
| listen | Whisper tiny.en | English text on standard output |

The GPU commands run the worker's integrity check on the primary file. A successful check says nothing about whether the picture, motion or sound matches the prompt. Inspect and listen to each result. The MP4 carries H.264 and lossless FLAC. Players with limited audio support may need an AAC preview. Preserve the originals for verification. For longer shots, different sizes, alternate weights or custom sampling, see the [worker guide](../README.md).

## Local prerequisites

Keep one copy of each accepted model on the machine. The tools read these files under the invoking user's home directory. They do not download files or contact an inference service.

- `models/realvisxl-v5-lightning/` contains `RealVisXL_V5.0_Lightning_fp16.safetensors` and `clip_bpe.bin`. The tokenizer may link to the shared SDXL copy.
- `models/ltx-2.3-distilled-fp8/` contains `ltx-2.3-22b-distilled-fp8.safetensors`, `gemma_3_12B_it_fp8_scaled.safetensors` and `tokenizer.model`. The standalone cinema worker also uses the spatial upscaler.
- `.local/share/omega-voice/kokoro/` contains `kokoro-v1_0.safetensors` and the selected `voices/VOICE_ID.safetensors`. The list command reports supported IDs. A missing pack fails at synthesis.
- `.local/share/omega-voice/whisper/` contains `model.safetensors` and `vocab.json` for tiny.en.
- The optional system CMU dictionary is `/usr/share/pocketsphinx/model/en-us/cmudict-en-us.dict`. If absent, the speaker announces the fallback to its built-in lexicon and spelling rules.

The speech tensor code comes from Omega Droids, revision `752d817e426491cde83cecb860c6435aa6775c26`, under `cockpit/voice`. The Linux port uses native Omega file, pipe, process and math operations. The original license and notice are in [voice](../voice). Model weights and dictionary data stay separate.
