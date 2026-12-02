#!/usr/bin/env python3
"""Native SSA capacity and long straight-line regression witnesses."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
BIN = Path(os.environ.get("KRU_R229_BIN", ROOT / "kru-wide180")).resolve()


def pressure(count):
    names = [f"v{i}" for i in range(count)]
    return ("fn main()->i32 {var i:i32=0; var sum:i32=0;\n"
            + "".join(f"var {n}:i32=getc();\n" for n in names)
            + "while i<2 {\n" + "".join(f"{n}+=1;\n" for n in names)
            + "i+=1;}\n" + "".join(f"sum+={n};\n" for n in names)
            + "ret sum;}\n")


def build(folder, name, source, data, expected, measure_rss=False):
    src, elf = folder / f"{name}.kru", folder / f"{name}.elf"
    src.write_text(source)
    rss = None
    if measure_rss:
        # On instrumented Python hosts, RUSAGE_CHILDREN reflects the Python
        # parent's resident set inherited during fork, not the tiny native
        # compiler's post-exec high-water mark. GNU time measures the actual
        # compiled executable's process tree independently.
        record = folder / f"{name}.rss"
        subprocess.run(["/usr/bin/time", "-f", "%M", "-o", str(record),
                        BIN, src, elf, "--ssa-cfg"], check=True, timeout=30)
        rss = int(record.read_text().strip())
    else:
        subprocess.run([BIN, src, elf, "--ssa-cfg"], check=True, timeout=30)
    execution = subprocess.run([elf], input=data, capture_output=True, timeout=10)
    assert (execution.returncode, execution.stdout, execution.stderr) == (expected, b"", b"")
    return elf.stat().st_size, rss


with tempfile.TemporaryDirectory() as path:
    folder = Path(path)
    assignments = "fn main()->i32 {var x:i32=0;\n" + "x+=1;\n"*5300 + "ret x;}\n"
    straight_size, compiler_rss_kib = build(folder, "straight", assignments, b"", 180,
                                            measure_rss=True)
    assert straight_size == 319
    assert compiler_rss_kib < 24*1024, ("straight-line proof retained full record rows",
                                        compiler_rss_kib)
    for count in (191, 750, 1800):
        build(folder, f"pressure{count}", pressure(count), bytes(count), (2*count) % 256)
print("R229 wide scaling: straight-line proof and strict SSA through 1,800 loop values passed")
