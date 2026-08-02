#!/usr/bin/env python3
"""Compile and upload an Arduino sketch from the Raspberry Pi with arduino-cli."""

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path


def die(msg, code=1):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(code)


def detect(wanted_port):
    """Return (port, fqbn) for the first recognised board, or None."""
    try:
        out = subprocess.run(
            ["arduino-cli", "board", "list", "--format", "json"],
            capture_output=True, text=True, check=True,
        ).stdout
        data = json.loads(out or "{}")
    except (subprocess.CalledProcessError, json.JSONDecodeError):
        return None

    for entry in data.get("detected_ports", []):
        port = entry.get("port", {}).get("address", "")
        if wanted_port and port != wanted_port:
            continue
        for board in entry.get("matching_boards", []):
            return port, board.get("fqbn", "")
    return None


def resolve_sketch(arg):
    """Accept a sketch folder or its .ino file; return the folder holding <name>.ino."""
    path = Path(arg).expanduser().resolve()
    if path.is_file():
        path = path.parent
    if not path.is_dir():
        die(f"not a directory: {path}")
    if not (path / f"{path.name}.ino").is_file():
        die(f"no {path.name}.ino in {path}")
    return path


def build_dir_for(name):
    """Fixed per-sketch build directory, so rebuilds are incremental."""
    cache = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))
    path = cache / "arduino-build" / name
    path.mkdir(parents=True, exist_ok=True)
    return path


def parse_args():
    parser = argparse.ArgumentParser(
        prog="upload-sketch.py",
        description=(
            "Compile and upload an Arduino sketch from the Raspberry Pi using arduino-cli.\n\n"
            "The board and port are auto-detected when not given. Compiled output is cached\n"
            "per sketch in ~/.cache/arduino-build/<sketch>, so repeat uploads are faster."
        ),
        epilog=(
            "examples:\n"
            "  upload-sketch.py                            upload the sketch in the current folder\n"
            "  upload-sketch.py ~/blink                    upload the sketch in ~/blink\n"
            "  upload-sketch.py ~/blink/blink.ino -m       upload, then open the serial monitor\n"
            "  upload-sketch.py -b arduino:avr:nano -p /dev/ttyUSB0\n"
            "  upload-sketch.py -m -r 115200               monitor at 115200 baud after upload\n\n"
            "requirements:\n"
            "  arduino-cli on PATH (run setup-pi.sh first)\n"
            "  sketch folder must contain <foldername>.ino"
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("sketch", nargs="?", default=".",
                        help="sketch folder or .ino file (default: current directory)")
    parser.add_argument("-b", "--fqbn", help="board, e.g. arduino:avr:uno (default: auto-detect)")
    parser.add_argument("-p", "--port", help="serial port, e.g. /dev/ttyACM0 (default: auto-detect)")
    parser.add_argument("-r", "--baud", default="9600", help="baud rate for -m (default: 9600)")
    parser.add_argument("-m", "--monitor", action="store_true",
                        help="open the serial monitor after a successful upload")
    return parser.parse_args()


def main():
    args = parse_args()

    if shutil.which("arduino-cli") is None:
        die("arduino-cli not found; run setup-pi.sh first")

    sketch = resolve_sketch(args.sketch)
    name = sketch.name
    port, fqbn = args.port, args.fqbn

    if not port or not fqbn:
        found = detect(args.port)
        if found:
            port = port or found[0]
            fqbn = fqbn or found[1]

    if not port:
        die("no board detected; plug it in or pass -p PORT")
    if not fqbn:
        die(f"could not identify the board on {port}; pass -b FQBN")

    print(f"==> Sketch: {name}")
    print(f"    Board:  {fqbn}")
    print(f"    Port:   {port}")

    cmd = [
        "arduino-cli", "compile", "--upload",
        "--fqbn", fqbn,
        "--port", port,
        "--build-path", str(build_dir_for(name)),
        str(sketch),
    ]

    print("==> Compiling and uploading")
    start = time.monotonic()
    try:
        result = subprocess.run(cmd)
    except KeyboardInterrupt:
        die("interrupted", code=130)
    if result.returncode != 0:
        die("compile or upload failed", code=result.returncode)
    print(f"==> Uploaded in {time.monotonic() - start:.1f}s")

    if args.monitor:
        print(f"==> Opening serial monitor at {args.baud} baud (Ctrl+C to exit)")
        os.execvp("arduino-cli", ["arduino-cli", "monitor", "-p", port,
                                  "-c", f"baudrate={args.baud}"])


if __name__ == "__main__":
    main()
