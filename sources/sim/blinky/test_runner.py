import sys
from pathlib import Path

from cocotb_tools.runner import get_runner


SIM_DIR = Path(__file__).resolve().parent
SIM_ROOT = SIM_DIR.parent
REPO_ROOT = SIM_DIR.parent.parent.parent
HDL_DIR = REPO_ROOT / "sources" / "hdl"

# cocotb imports the test module as a top-level name, so shared helpers under
# sources/sim must be on PYTHONPATH (copied from sys.path by the runner).
sys.path.insert(0, str(SIM_ROOT))


def main() -> None:
    runner = get_runner("verilator")

    try:
        runner.build(
            sources=[
                HDL_DIR / "blinky.sv",
                SIM_DIR / "tb_blinky.v",
            ],
            hdl_toplevel="tb_blinky",
            always=True,
            build_dir=SIM_DIR / "sim_build",
            timescale=("1ns", "1ps"),
            waves=True,
            log_file=SIM_DIR / "sim_build" / "build.log",
        )
    except Exception as e:
        print(f"Build failed:\n{e}", file=sys.stderr)
        exit(1)

    try:
        runner.test(
            hdl_toplevel="tb_blinky",
            test_module="tb_blinky",
            build_dir=SIM_DIR / "sim_build",
            waves=True,
        )
    except Exception as e:
        print(f"Run failed:\n{e}", file=sys.stderr)
        exit(1)


if __name__ == "__main__":
    main()
