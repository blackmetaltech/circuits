# CIRCUITS: day-to-day commands. Run `make help`.
#   make run SAVE=fresh      play from the beginning: a new empty separate save (wiped at each SAVE=fresh start); your own save is not touched
#   make run SAVE=continue   go on with that separate save where you stopped
# Plain POSIX make + bash. No paths outside this repo are assumed; the GPU settings come from core/qa/gpu-shot.sh.

SHELL := /bin/bash
.SHELLFLAGS := -eo pipefail -c
.DEFAULT_GOAL := help

GAME      := CIRCUITS
GODOT     ?= godot
WIN       ?= 1000x640
RUN_LOG   ?= build/run.log
SIDECAR   := godot/sidecar/bridge.mjs
IMPORTED  := godot/.godot/global_script_class_cache.cfg
SRCS      := $(shell find src core/ts -type f 2>/dev/null) vite.bridge.config.ts package.json

# Game-specific switches (the only block that differs between the games).
NOSAVE_ENV  := CB_NOSAVE=1
CLASSIC_ENV := CB_LOOK=stall
LEVEL_ENV    = $(if $(CLASSIC),CB_TICKET=$(LEVEL),CB_L2=job CB_L2_TICKET=$(LEVEL))

# Rendering. Default: Forward+ on the NVIDIA GPU (the desktop itself runs on the integrated AMD GPU, and the user
# environment may point VK_ICD_FILENAMES at a missing file, which silently drops Godot to software rendering).
# LOW=1: compatibility renderer on the integrated GPU.
NVIDIA_ICD ?= /usr/share/vulkan/icd.d/nvidia_icd.json
ifdef LOW
RENDER  := gl_compatibility
GPU_ENV := -u VK_ICD_FILENAMES
else
RENDER  := forward_plus
GPU_ENV := VK_ICD_FILENAMES=$(NVIDIA_ICD) __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only
endif
RUN_ENV :=
ifdef CLASSIC
RUN_ENV += $(CLASSIC_ENV)
endif
ifdef LEVEL
RUN_ENV += $(LEVEL_ENV) $(NOSAVE_ENV)
endif
ifneq ($(filter $(SAVE),fresh continue),)
RUN_ENV += XDG_DATA_HOME=$(CURDIR)/build/fresh-data
endif

.PHONY: help run build test flows wirepix shots export clean distclean deps import

help: ## List the targets
	@echo "$(GAME): make <target>"
	@awk 'BEGIN{FS=":.*## "} /^[a-zA-Z_-]+:.*## /{printf "  make %-10s %s\n",$$1,$$2}' $(MAKEFILE_LIST)
	@echo "Options for run:  LOW=1 (compatibility renderer, integrated GPU)  CLASSIC=1 (classic look)"
	@echo "                  LEVEL=<id> (open a level; the run does not touch your save)  WIN=WxH (window size, default $(WIN))"
	@echo "                  SAVE=fresh (play from the beginning on a new separate save)  SAVE=continue (go on with that save)"

deps:
	@test -d core/ts || { echo "core/ is empty: run 'git submodule update --init' (needs access to the core repo)"; exit 1; }
	@test -d node_modules || pnpm install --frozen-lockfile

$(SIDECAR): $(SRCS) | deps
	npx vite build -c vite.bridge.config.ts

$(IMPORTED): | deps
	@mkdir -p build
	$(GODOT) --headless --path godot --import >build/import.log 2>&1 || { tail -20 build/import.log; exit 1; }

import:
	@mkdir -p build
	$(GODOT) --headless --path godot --import >build/import.log 2>&1 || { tail -20 build/import.log; exit 1; }

build: $(SIDECAR) import ## Build the engine sidecar and run the Godot import

run: $(SIDECAR) $(IMPORTED) ## Play the game in a window (Forward+ on the NVIDIA GPU)
	@mkdir -p build
	@if [ -z "$(LOW)" ] && [ ! -f "$(NVIDIA_ICD)" ]; then echo "run: $(NVIDIA_ICD) not found; the game will use whatever GPU Vulkan finds"; fi
	@if [ -n "$(CLASSIC)" ] && [ -z "$(CLASSIC_ENV)" ]; then echo "run: $(GAME) has no classic look switch; CLASSIC=1 is ignored"; fi
	@if [ -n "$(LEVEL)" ] && [ -z "$(LEVEL_ENV)" ]; then echo "run: $(GAME) has no level hook yet; LEVEL is ignored"; fi
	@if [ -n "$(SAVE)" ] && [ -z "$(filter $(SAVE),fresh continue)" ]; then echo "run: SAVE=$(SAVE) is not known (fresh or continue)"; exit 2; fi
	@if [ "$(SAVE)" = "fresh" ]; then rm -rf build/fresh-data; mkdir -p build/fresh-data; echo "New empty save in build/fresh-data (your own save is not touched)."; fi
	@if [ "$(SAVE)" = "continue" ]; then mkdir -p build/fresh-data; echo "Going on with the separate save in build/fresh-data."; fi
	@echo "starting $(GAME) ($(RENDER)); log: $(RUN_LOG)"
	cd godot && env DISPLAY=$${DISPLAY:-:0.0} $(GPU_ENV) $(RUN_ENV) $(GODOT) --path . --rendering-method $(RENDER) --windowed --resolution $(WIN) 2>&1 | tee ../$(RUN_LOG)

test: | deps ## Typecheck and run the unit tests (4 workers)
	npx tsc --noEmit
	npx vitest run --maxWorkers=4 --minWorkers=1

flows: $(SIDECAR) $(IMPORTED) ## Run the Godot flow suite (strict shared runner)
	bash scripts/flows.sh build/flows

wirepix: $(SIDECAR) $(IMPORTED) ## Pixel check of drawn wires on the software (Compatibility) renderer under Xvfb; not part of flows (needs a real renderer)
	@mkdir -p build/wirepix
	LP_NUM_THREADS=4 XDG_DATA_HOME=$$(mktemp -d) WP_OUT=$(CURDIR)/build/wirepix xvfb-run -a -s "-screen 0 1280x800x24" $(GODOT) --path godot --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1280x800 -s res://tests/look2_wirepix_flow.gd 2>&1 | tee build/wirepix/log.txt | grep -E "^ +(ok|FAIL|skip)|renderer|checks"
	@grep -q " 0 failed" build/wirepix/log.txt

shots: $(SIDECAR) $(IMPORTED) ## Take screenshots on the NVIDIA GPU into build/shots
	@mkdir -p build/shots
	zsh core/qa/gpu-shot.sh 1280x800 $(CURDIR)/build/shots/workbench.png CB_L2_TICKET=1-1
	zsh core/qa/gpu-shot.sh 1280x800 $(CURDIR)/build/shots/classic.png CB_LOOK=stall CB_SCREEN=stall CB_TICKET=1-1

export: ## Build the Linux release bundle locally, no upload: make export VERSION=vX.Y.Z
	@test -n "$(VERSION)" || { echo "usage: make export VERSION=vX.Y.Z (builds only; no upload, no tag)"; exit 1; }
	bash scripts/release-local.sh $(VERSION) . --no-upload

clean: ## Remove build outputs (sidecar, logs, shots). Saves and the Godot import stay
	rm -rf $(SIDECAR) build/run.log build/import.log build/shots build/flows

distclean: clean ## clean, and also remove the Godot import cache
	rm -rf godot/.godot
