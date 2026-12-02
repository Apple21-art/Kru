#!/usr/bin/env python3
"""Verify the pinned wide backend on the real public CLI path."""
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]

with tempfile.TemporaryDirectory() as dirname:
    directory = Path(dirname)
    driver, backend = [directory/n for n in ("kru", "kru-wide180")]
    for file in (driver, backend):
        shutil.copy2(ROOT/file.name, file)
    source = ROOT/"tests/r228/loop_rotate.kru"
    output = directory/"out"
    command = [driver, "ssa-cfg-build", source, output]
    subprocess.run(command, check=True)
    assert subprocess.run([output], input=bytes([16])).returncode == 231
    output.unlink()
    image = bytearray(backend.read_bytes())
    image[-1] ^= 0x80
    backend.write_bytes(image)
    result = subprocess.run(command, capture_output=True)
    assert result.returncode == 78 and b"hash mismatch" in result.stderr and not output.exists()
print("R229 public driver: pinned wide build accepted and tampered backend rejected")
