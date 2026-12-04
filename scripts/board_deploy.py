#!/usr/bin/env python3
"""Copy changed boot files from the Yocto deploy directory to a running board over SSH and reboot it."""

from __future__ import annotations

import argparse
import hashlib
import subprocess
import sys
import time
from pathlib import Path


REPOSITORY_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_DEPLOY_DIR = (
    REPOSITORY_ROOT / "sources/yocto/build/tmp/deploy/images/zybo_machine"
)
DEFAULT_HOST = "root@zybo.local"
BOOT_DIR = "/boot"
# Deploy directory name -> name on the board's FAT boot partition
BOOT_FILES = {
    "boot.bin": "BOOT.bin",
    "boot.scr": "boot.scr",
    "uImage": "uImage",
    "system.dtb": "system.dtb",
}
# The board regenerates its host keys on every reflash, so don't pin them
SSH_OPTIONS = [
    "-o",
    "BatchMode=yes",
    "-o",
    "ConnectTimeout=5",
    "-o",
    "StrictHostKeyChecking=no",
    "-o",
    "UserKnownHostsFile=/dev/null",
    "-o",
    "LogLevel=ERROR",
]


def ssh(
    host: str, command: str, stdin: str | None = None, check: bool = True
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["ssh", "-x", *SSH_OPTIONS, host, command],
        input=stdin,
        capture_output=True,
        text=True,
        check=check,
    )


def md5(file: Path) -> str:
    return hashlib.md5(file.read_bytes()).hexdigest()


def remote_md5s(host: str, names: list[str]) -> dict[str, str] | None:
    """Checksums of the boot files on the board, or None if it can't be reached."""
    result = ssh(
        host, f"cd {BOOT_DIR} && md5sum {' '.join(names)} 2>/dev/null", check=False
    )
    # ssh exits with 255 on its own errors; md5sum exits with 1 for missing files
    if result.returncode == 255:
        print(
            f"Cannot reach {host}: {result.stderr.strip() or 'ssh failed'}",
            file=sys.stderr,
        )
        return None
    sums = {}
    for line in result.stdout.splitlines():
        digest, name = line.split(maxsplit=1)
        sums[name] = digest
    return sums


def wait_for_board(host: str, timeout: float) -> str | None:
    # Give the board time to actually go down before polling
    time.sleep(10)
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        result = ssh(host, "uname -v", check=False)
        if result.returncode == 0:
            return result.stdout.strip()
        time.sleep(3)
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--host", default=DEFAULT_HOST, help=f"SSH target (default: {DEFAULT_HOST})"
    )
    parser.add_argument("--deploy-dir", type=Path, default=DEFAULT_DEPLOY_DIR)
    parser.add_argument(
        "--files",
        nargs="+",
        choices=list(BOOT_FILES),
        default=list(BOOT_FILES),
        help="Deploy files to consider (default: all)",
    )
    parser.add_argument(
        "--force", action="store_true", help="Copy and reboot even if nothing changed"
    )
    parser.add_argument("--no-reboot", action="store_true")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Only list the files that would be copied",
    )
    parser.add_argument(
        "--wait",
        type=float,
        default=120.0,
        help="Seconds to wait for the board after reboot (0: don't wait)",
    )
    args = parser.parse_args()

    local = {}
    for name in args.files:
        file = (args.deploy_dir / name).resolve()
        if not file.is_file():
            print(
                f"Missing {name!r} in {args.deploy_dir.as_posix()!r}", file=sys.stderr
            )
            return 1
        local[BOOT_FILES[name]] = (file, md5(file))

    remote = remote_md5s(args.host, list(local))
    if remote is None:
        return 1
    changed = [
        name
        for name, (_, digest) in local.items()
        if args.force or remote.get(name) != digest
    ]
    if not changed:
        print("Board is up to date, nothing to do")
        return 0
    if args.dry_run:
        print(f"Would update {', '.join(changed)}")
        return 0

    # Upload under temporary names, verify, then replace, so an interrupted copy never leaves a truncated boot file
    for name in changed:
        file, _ = local[name]
        print(f"Copying {file.name} -> {args.host}:{BOOT_DIR}/{name}")
        # No -q: it would also hide ssh's own error messages
        copy = subprocess.run(
            ["scp", *SSH_OPTIONS, str(file), f"{args.host}:{BOOT_DIR}/{name}.new"],
            check=False,
        )
        if copy.returncode != 0:
            print(f"Copying {name} failed, boot files left unchanged", file=sys.stderr)
            ssh(
                args.host,
                f"cd {BOOT_DIR} && rm -f {' '.join(n + '.new' for n in changed)}",
                check=False,
            )
            return 1

    checklist = "".join(f"{local[name][1]}  {name}.new\n" for name in changed)
    moves = " && ".join(f"mv {name}.new {name}" for name in changed)
    result = ssh(
        args.host,
        f"cd {BOOT_DIR} && md5sum -c - && {moves} && sync",
        stdin=checklist,
        check=False,
    )
    if result.returncode != 0:
        print(
            f"Verification on the board failed, boot files left unchanged:\n{result.stdout}{result.stderr}",
            file=sys.stderr,
        )
        ssh(
            args.host,
            f"cd {BOOT_DIR} && rm -f {' '.join(name + '.new' for name in changed)}",
            check=False,
        )
        return 1
    print(f"Updated {', '.join(changed)}")

    if args.no_reboot:
        return 0
    print("Rebooting board")
    # The connection usually drops during reboot, so ignore the exit code
    ssh(args.host, "reboot", check=False)
    if args.wait <= 0:
        return 0
    version = wait_for_board(args.host, args.wait)
    if version is None:
        print(
            f"Board did not come back within {args.wait:.0f} s, check the serial console",
            file=sys.stderr,
        )
        return 1
    print(f"Board is back: {version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
