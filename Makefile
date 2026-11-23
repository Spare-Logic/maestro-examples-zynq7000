# ------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------

# Parameters
VIVADO_PROJECT := zybo_vivado
YOCTO_PROJECT  := zybo_yocto
MACHINE        := zybo_machine
IMAGE          := petalinux-image-minimal

# Paths
ROOT_DIR        := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
VIVADO_DIR      := $(ROOT_DIR)Projects/$(VIVADO_PROJECT)/
HARDWARE_DIR    := $(ROOT_DIR)hardware/
YOCTO_DIR       := $(ROOT_DIR)sources/yocto/
YOCTO_BUILD_DIR := $(YOCTO_DIR)build/
SDT_DIR         := $(YOCTO_DIR)sdt/
SIM_DIR         := $(ROOT_DIR)sources/sim/

# Artifacts
XSA_FILE := $(HARDWARE_DIR)$(VIVADO_PROJECT).xsa
WIC_FILE := $(HARDWARE_DIR)$(YOCTO_PROJECT).wic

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
	$(MAESTRO) yocto add-layer ../meta-zybo

$(SDT_DIR): $(XSA_FILE)
	rm -rf $(SDT_DIR)
	$(MAESTRO) vitis sdtgen $(XSA_FILE) $(SDT_DIR)

$(YOCTO_BUILD_DIR)gen-machine-conf: $(SDT_DIR) $(YOCTO_DIR)setupsdk
	rm -rf $(YOCTO_BUILD_DIR)gen-machine-conf
	$(MAESTRO) yocto gen-machine-config $(MACHINE) --hw-description-dir $(SDT_DIR)

$(WIC_FILE): $(YOCTO_BUILD_DIR)gen-machine-conf
	MACHINE=$(MACHINE) $(MAESTRO) yocto bitbake $(IMAGE)
	cp $(YOCTO_BUILD_DIR)tmp/deploy/images/$(MACHINE)/$(IMAGE)-$(MACHINE).wic $(WIC_FILE)

yocto_build: $(WIC_FILE)

runqemu:
	apptainer exec --pwd /workspace/$(notdir $(patsubst %/,%,$(ROOT_DIR)))/sources/yocto \
		--ipc --writable-tmpfs --bind $(ROOT_DIR)..:/workspace:rw \
		$(ROOT_DIR).maestro/cache/apptainer/yocto.sif \
		bash -c "source setupsdk && runqemu $(MACHINE) nographic slirp"

.PHONY: yocto_build runqemu

# ------------------------------------------------------------------
# Other targets
# ------------------------------------------------------------------

lint:
	$(MAESTRO) verible format sources/hdl/* sources/sim/*/*.v
	$(MAESTRO) verible lint sources/hdl/* sources/sim/*/*.v

board_deploy:
	uv run $(ROOT_DIR)scripts/board_deploy.py

sim-%:
	uv run $(SIM_DIR)$*/test_runner.py

copy_raw:
	cp $(YOCTO_BUILD_DIR)tmp/deploy/images/$(MACHINE)/boot.bin $(HARDWARE_DIR)/BOOT.bin
	cp $(YOCTO_BUILD_DIR)tmp/deploy/images/$(MACHINE)/boot.scr $(YOCTO_BUILD_DIR)tmp/deploy/images/$(MACHINE)/system.dtb $(YOCTO_BUILD_DIR)tmp/deploy/images/$(MACHINE)/uImage $(HARDWARE_DIR)

test_slirp:
	ssh -p 2222 root@127.0.0.1 'sh -s guest' < scripts/test_slirp.sh

.PHONY: board_deploy lint sim-% copy_raw test_slirp
	