# ------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------

# Parameters: select the board with `make BOARD=<name>`; the rest derive from it
BOARD          ?= zybo
VIVADO_PROJECT := $(BOARD)_vivado
YOCTO_PROJECT  := $(BOARD)_yocto
MACHINE        := $(BOARD)_machine
IMAGE          := petalinux-image-minimal
BOARD_HOST     := root@$(BOARD).local

# Layers added to the shared Yocto build (all boards build from the same build dir)
YOCTO_LAYERS := meta-common meta-zybo meta-ebaz

# Paths
ROOT_DIR        := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
VIVADO_DIR      := $(ROOT_DIR)Projects/$(VIVADO_PROJECT)/
HARDWARE_DIR    := $(ROOT_DIR)hardware/
YOCTO_DIR       := $(ROOT_DIR)sources/yocto/
YOCTO_BUILD_DIR := $(YOCTO_DIR)build/
SDT_DIR         := $(YOCTO_DIR)sdt/$(BOARD)/
SIM_DIR         := $(ROOT_DIR)sources/sim/
DEPLOY_DIR      := $(YOCTO_BUILD_DIR)tmp/deploy/images/$(MACHINE)/

# Artifacts
XSA_FILE := $(HARDWARE_DIR)$(VIVADO_PROJECT).xsa
WIC_FILE := $(HARDWARE_DIR)$(YOCTO_PROJECT).wic
# Written by gen-machine-config; one per machine
MACHINE_CONF := $(YOCTO_BUILD_DIR)conf/machine/$(MACHINE).conf

MAESTRO := uv run maestro

# ------------------------------------------------------------------
# Default target: Full Yocto build
# ------------------------------------------------------------------

all: yocto_build

.PHONY: all

# ------------------------------------------------------------------
# Vivado / HoG targets
# ------------------------------------------------------------------

$(VIVADO_DIR):
	$(MAESTRO) hog create --project $(VIVADO_PROJECT)

hog_create: $(VIVADO_DIR)

$(XSA_FILE):
	$(MAESTRO) hog workflow $(VIVADO_PROJECT)
	$(MAESTRO) hog copy-output-files $(VIVADO_PROJECT) $(HARDWARE_DIR)

hog_build: $(XSA_FILE)

vivado_open:
	cd $(VIVADO_DIR) && vivado $(VIVADO_PROJECT).xpr

.PHONY: hog_create hog_build vivado_open

# ------------------------------------------------------------------
# Yocto targets
# ------------------------------------------------------------------

$(YOCTO_DIR)setupsdk:
	$(MAESTRO) yocto repo-init

# Add each layer in YOCTO_LAYERS that bblayers.conf doesn't list yet
yocto_layers: $(YOCTO_DIR)setupsdk
	@$(foreach layer,$(YOCTO_LAYERS),\
		grep -qsE '/$(layer)[[:space:]]' $(YOCTO_BUILD_DIR)conf/bblayers.conf \
			|| $(MAESTRO) yocto add-layer ../$(layer) || exit 1;)

$(SDT_DIR): $(XSA_FILE)
	rm -rf $(SDT_DIR)
	$(MAESTRO) vitis sdtgen $(XSA_FILE) $(SDT_DIR)

$(MACHINE_CONF): $(SDT_DIR) | yocto_layers
	$(MAESTRO) yocto gen-machine-config $(MACHINE) --hw-description-dir $(SDT_DIR)

# Always run bitbake: it decides what is out of date (e.g. edited layer files)
$(WIC_FILE): $(MACHINE_CONF) FORCE
	MACHINE=$(MACHINE) $(MAESTRO) yocto bitbake $(IMAGE)
	cp $(DEPLOY_DIR)$(IMAGE)-$(MACHINE).wic $(WIC_FILE)

yocto_build: $(WIC_FILE)

runqemu:
	apptainer exec --pwd /workspace/$(notdir $(patsubst %/,%,$(ROOT_DIR)))/sources/yocto \
		--ipc --writable-tmpfs --bind $(ROOT_DIR)..:/workspace:rw \
		$(ROOT_DIR).maestro/cache/apptainer/yocto.sif \
		bash -c "source setupsdk && runqemu $(MACHINE) nographic slirp"

.PHONY: yocto_layers yocto_build runqemu

# ------------------------------------------------------------------
# Other targets
# ------------------------------------------------------------------

lint:
	$(MAESTRO) verible format sources/hdl/* sources/sim/*/*.v
	$(MAESTRO) verible lint sources/hdl/* sources/sim/*/*.v

board_deploy:
	uv run $(ROOT_DIR)scripts/board_deploy.py --host $(BOARD_HOST) --deploy-dir $(DEPLOY_DIR)

sim-%:
	uv run $(SIM_DIR)$*/test_runner.py

copy_raw:
	cp $(DEPLOY_DIR)boot.bin $(HARDWARE_DIR)BOOT.bin
	cp $(DEPLOY_DIR)boot.scr $(DEPLOY_DIR)system.dtb $(DEPLOY_DIR)uImage $(HARDWARE_DIR)

test_slirp:
	ssh -p 2222 root@127.0.0.1 'sh -s guest' < scripts/test_slirp.sh

.PHONY: board_deploy lint sim-% copy_raw test_slirp

FORCE:
	