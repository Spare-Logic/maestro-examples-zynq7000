# Maestro Examples for Zynq-7000

Example project for [maestro](https://github.com/Spare-Logic/maestro) on Zynq-7000 boards.
It builds a Vivado block design with [Hog](https://gitlab.com/hog-cern/Hog), a PetaLinux-style Yocto image (AMD `rel-v2025.2`) from the exported hardware, and simulates the HDL with cocotb.
All boards share `sources/hdl/blinky.sv`, which blinks an LED at 1 Hz.

## Boards

`BOARD` selects the board for every target, e.g. `make BOARD=ebaz`. The default is `zybo`.

| `BOARD` | Board | Part | Block design |
|---|---|---|---|
| `zybo` | Digilent Zybo Z7-20 | XC7Z020-1CLG400C | `sources/bd/design_1.tcl` |
| `ebaz` | EBAZ4205 | XC7Z010-1CLG400C | `sources/bd/ebaz.tcl` |

### Zybo Z7-20

The block design has the Zynq PS, AXI GPIO for the buttons, switches, RGB LEDs and LD0–LD2, AXI IIC for a Pmod temperature sensor on JB, and blinky on LD3.

### EBAZ4205

The block design has the Zynq PS, with the IP101GA Ethernet PHY on ENET0 over EMIO (100 Mbit MII), blinky on the green LED, the red LED as a Linux heartbeat LED (`/sys/class/leds/red`, on EMIO GPIO), and AXI GPIO for the keypad and LEDs of an accessory board: keys on T19, P19, U20, U19, V20 (active low) and LEDs on H18, K17, E19 (active high).
On the board they are the GPIO lines `key0`–`key4` and `led0`–`led2`, e.g. `gpiomon --edges both key0` or `gpioset -t0 led0=1`.
The board needs a few hardware changes first, see [EBAZ4205 board changes](#ebaz4205-board-changes).

## Prerequisites

- AMD Vivado and Vitis 2025.2 (Vitis provides `sdtgen` for the Yocto step)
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
| `make runqemu` | Boot the built Yocto image in QEMU (serial console in the terminal, exit with `Ctrl-A X`) |
| `make test_slirp` | Run the guest-side network checks over SSH on the QEMU guest (run while `make runqemu` is up) |
| `make board_deploy` | Copy changed boot files to a running board over SSH and reboot it |
| `make sim-<name>` | Run the simulation in `sources/sim/<name>` |

Each step builds its prerequisites first: `yocto_build` runs `hog_build` if `hardware/<board>_vivado.xsa` is missing.
Targets are file-based, so delete an output (e.g. the `.xsa` or `sources/yocto/sdt/<board>/`) to force it to rebuild.
`yocto_build` always runs bitbake, which rebuilds whatever changed in the layers.

## Local configuration

Machine-specific settings go in `maestro.local.yml`, which is gitignored.
Copy `maestro.local.yml.example` and uncomment the Apptainer executor to run the Yocto build in a container.
See maestro's [Yocto and Apptainer guide](https://github.com/Spare-Logic/maestro/blob/main/docs/guides/yocto-and-apptainer.md).

Settings such as `BOARD`, `IMAGE` and `YOCTO_LAYERS` are at the top of the `Makefile` and can be overridden on the command line (`make VAR=value <target>`).
`BOARD` (default `zybo`) selects the Hog project `<board>_vivado`, the Yocto machine `<board>_machine` and the deploy host `root@<board>.local`.
All boards share one Yocto build directory and its sstate cache.

## Simulation

Located at `sources/sim`.

For example, to run the `blinky` simulation:

```bash
make sim-blinky
```

Which works with any subdirectory under `sources/sim` with a `test_runner.py` file.
Simulations run on Verilator.
Waveforms are written to `sources/sim/<name>/sim_build/`.

## On the board

The image is meant for development, not deployment:

- `eth0` has a static address: `192.168.50.105/24` on the Zybo, `192.168.50.106/24` on the EBAZ4205 (`sources/yocto/meta-<board>/recipes-core/init-ifupdown/files/<board>_machine/interfaces`).
- `root` logs in without a password, on the serial console and over SSH.

`make board_deploy` copies changed boot files to `root@<board>.local` (mDNS) over SSH and reboots the board.
For another address, run `uv run scripts/board_deploy.py --host root@<ip>`.

Board-independent Yocto settings (image packages, mDNS, hostname) are in `sources/yocto/meta-common`; each board's layer only holds what is specific to it.

### EBAZ4205 board changes

The EBAZ4205 is a former mining-controller board, and it needs these changes for this image:

- Boot from the SD card: it boots from NAND by default; move resistor R2584 to R2577.
- Serial console: UART1 (MIO 24/25) is on header J7, which is usually not populated.
- Ethernet: the PL drives the PHY's 25 MHz clock (FCLK1 on U18), so boards without crystal Y3 work. The PHY is 100 Mbit only.

## QEMU

`make runqemu` boots the image from `sources/yocto/build` in QEMU without a board.
It runs `apptainer` directly rather than through maestro, because maestro does not forward stdin to the console.
It uses the container image maestro built (`.maestro/cache/apptainer/yocto.sif`), so run a maestro Yocto step such as `make yocto_build` first.

QEMU uses user-mode networking (slirp): the guest is `10.0.2.15`, the gateway `10.0.2.2`, and `runqemu` forwards host `2222` to guest `22` and host `2323` to guest `23`.
The static `192.168.50.105` address from [On the board](#on-the-board) does not apply here, because the kernel configures the interface over DHCP.

```bash
ssh -p 2222 root@localhost
```

`scripts/test_slirp.sh` tests the link from both sides:

```bash
scripts/test_slirp.sh host   # host: port 2222 reaches the guest's sshd
make test_slirp              # guest, over SSH: has 10.0.2.15, reaches 10.0.2.2, sshd listens on :22
```

The guest checks can also be run in the QEMU console with `sh test_slirp.sh guest`.

## License

Licensed under the [Apache License 2.0](LICENSE).
