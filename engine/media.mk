# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# From the repository root on AArch64 Linux. Only assembly, build and tests here.
OMC ?= seed/out/omc
INSPECTOR ?= omega-inspector
OUT_DIR ?= build/omega-diffusion
APP := apps/omega-diffusion
V := $(APP)/voice
PHASE := src/algebra/phase_twin.om
B := $(OUT_DIR)
M := $(B)/omega-media
.SUFFIXES:
.DELETE_ON_ERROR:
.SECONDARY:
.PHONY: all workers speech check check-voice
all: speech workers

workers: | $(B)
	OMC="$(OMC)" $(APP)/build-standalone.sh --core --out "$(abspath $(B))" --keep-om

$(B):
	mkdir -p $@

speech: $(M) $(B)/omega-speak $(B)/omega-listen

$(M): $(APP)/src/media.om | $(B)
	$(OMC) --out "$@" < "$<"
	chmod +x "$@"

$(B)/omega-%.om: $(V)/%-data.om $(V)/%-core.om $(V)/%.om $(V)/host.om $(V)/angle.om $(PHASE) $(APP)/media.mk | $(B)
	@set -e; { echo om2; cat "$<"; \
	  sed -n '/^const PT_PI /,/^fn pt_atan_pos /{ /^fn pt_atan_pos /!p; }' $(PHASE); \
	  cat $(V)/angle.om; \
	  sed -n '/^fn pt_atan2 /,/^fn pt_pow10 /{ /^fn pt_pow10 /!p; }' $(PHASE); \
	  cat $(V)/host.om; sed '/^om2$$/d' $(V)/$*-core.om; cat $(V)/$*.om; } > "$@"

$(B)/omega-%: $(B)/omega-%.om
	$(OMC) --out "$@" < "$<"
	chmod +x "$@"

# Host controls. No model files, GPU or live reservation needed.
check: speech
	@set -eu; for f in $(APP)/src/media.om $(B)/omega-speak.om $(B)/omega-listen.om; do \
	  $(INSPECTOR) scan "$$f" --strict --json; done
	@set -eu; d=$$(mktemp -d "$(abspath $(B))/controls.XXXXXXXX"); \
	  trap 'rmdir "$$d"' EXIT; \
	  expect() { expected=$$1; shift; rc=0; "$$@" || rc=$$?; \
	    test "$$rc" = "$$expected" || { echo "expected $$expected, got $$rc for $$*"; exit 1; }; }; \
	  $(M) voices | grep -F af_heart; \
	  expect 2 $(M) bogus; \
	  expect 3 $(M) voice "$$d" "Keep this directory."; \
	  expect 73 env -u SPARK_WINDOW -u AIEN_GB10_LOCK_HELD $(M) image "$$d/new" test; \
	  expect 3 $(M) listen "$(APP)/src/media.om"; \
	  expect 3 $(B)/omega-speak "$$d" bad "$$d/no.wav" Test; \
	  expect 7 $(B)/omega-speak "$$d" af_heart "$$d/no.wav" 42; \
	  expect 5 $(B)/omega-speak "$$d" af_heart "$$d/no.wav" Test; \
	  test ! -e "$$d/no.wav"; echo "Media host controls passed"

# Keep the recordings and transcripts under a fresh name for listening.
check-voice: check
	@set -eu; d=$$(mktemp -d "$(abspath $(B))/voice.XXXXXXXX"); echo "$$d"; \
	  $(M) voice "$$d/heart" "Good morning. Omega is ready."; \
	  $(M) listen "$$d/heart/voice.wav" >"$$d/heart.txt"; \
	  grep -iE '^ *Good morning[,.]? Omega is ready[.]? *$$' "$$d/heart.txt"; \
	  $(M) voice "$$d/river" "The river runs through the forest." bm_george; \
	  $(M) listen "$$d/river/voice.wav" >"$$d/river.txt"; \
	  grep -iE '^ *The river runs through the forest[.]? *$$' "$$d/river.txt"

# Run only in an admitted window, after building. Keep originals for visual and listening checks.
.PHONY: check-gpu
check-gpu:
	@set -eu; test -n "$$SPARK_WINDOW"; test "$$AIEN_GB10_LOCK_HELD" = 1; \
	  d=$$(mktemp -d "$(abspath $(B))/renders.XXXXXXXX"); echo "$$d"; \
	  $(M) image "$$d/still" "A kingfisher on a mossy branch above a forest stream." 707; \
	  $(M) sound "$$d/sea" "Waves breaking on a pebble beach. No speech or music." 710; \
	  $(M) video "$$d/splash" "A strawberry drops into water. A splash, then bubbles. No speech or music." 709; \
	  $(B)/omega-av-worker-gb10 --verify "$$d/splash/clip.wav"; \
	  $(B)/omega-av-worker-gb10 --verify "$$d/splash/clip.omav"
