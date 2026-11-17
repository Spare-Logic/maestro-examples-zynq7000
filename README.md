# Zybo Maestro Example Project

Example project for [maestro](https://github.com/Spare-Logic/maestro) on the Digilent Zybo Z7-20 (XC7Z020-1CLG400C).
It builds a Vivado block design with [Hog](https://gitlab.com/hog-cern/Hog), a PetaLinux-style Yocto image (AMD `rel-v2025.2`) from the exported hardware, and simulates the HDL with cocotb.

The block design has the Zynq PS, AXI GPIO for the buttons, switches, RGB LEDs and LD0–LD2, AXI IIC for a Pmod temperature sensor on JB, and `sources/hdl/blinky.sv`, which blinks LD3 at 1 Hz.

## Prerequisites

- AMD Vivado and Vitis 2025.2.1 (Vitis provides `sdtgen` for the Yocto step)
- [uv](https://docs.astral.sh/uv/)
- A Yocto-capable Linux host, or [Apptainer](https://apptainer.org/) to build inside maestro's Yocto container (see [Local configuration](#local-configuration))
- [Verilator](https://www.veripool.org/verilator/) 5.036 or newer for simulation

## Setup

Clone with the Hog submodule:

```bash
git clone --recursive <repo-url>
# or, in an existing clone:
git submodule update --init
```

## Commands

| Target | Description |
|---|---|
| `make` / `make all` | Full build, same as `make yocto_build` |
| `make hog_create` | Create the Vivado project from the Hog configuration |
| `make hog_build` | Run the Hog workflow and copy the XSA to `hardware/` |
| `make vivado_open` | Open the Vivado project GUI |
| `make yocto_build` | Generate the SDT and machine config, bitbake the image, copy the `.wic` to `hardware/` |
| `make board_deploy` | Copy changed boot files to a running board over SSH and reboot it |
| `make sim-<name>` | Run the simulation in `sources/sim/<name>` |

Each step builds its prerequisites first: `yocto_build` runs `hog_build` if `hardware/zybo_vivado.xsa` is missing.
Targets are file-based, so delete an output (e.g. the `.xsa` or `sources/yocto/sdt/`) to force it to rebuild.

## Local configuration

Machine-specific settings go in `maestro.local.yml`, which is gitignored.
Copy `maestro.local.yml.example` and uncomment the Apptainer executor to run the Yocto build in a container.
See maestro's [Yocto and Apptainer guide](https://github.com/Spare-Logic/maestro/blob/main/docs/guides/yocto-and-apptainer.md).

Settings such as `VIVADO_PROJECT`, `MACHINE` and `IMAGE` are at the top of the `Makefile` and can be overridden on the command line (`make VAR=value <target>`).

## Simulation

Located at `sources/sim`.

For example, to run the `blinky` simulation:

```bash
make sim-blinky
```

Which works with any subdirectory under `sources/sim` with a `test_runner.py` file.
Simulations run on Verilator.
Waveforms are written to `sources/sim/<name>/sim_build/`.

## Board

The image is meant for development, not deployment:

- `eth0` has the static address `192.168.50.105/24` (`sources/yocto/meta-zybo/recipes-core/init-ifupdown/files/interfaces`).
- `root` logs in without a password, on the serial console and over SSH.

`make board_deploy` copies changed boot files to `root@zybo.local` (mDNS) over SSH and reboots the board.
For another address, run `uv run scripts/board_deploy.py --host root@<ip>`.

## License

Licensed under the [Apache License 2.0](LICENSE).
