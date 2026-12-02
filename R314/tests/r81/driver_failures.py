#!/usr/bin/env python3
"""First-party verification: I/O fault injection and file-kind rejection."""
from pathlib import Path
import ctypes as C
import json
import os
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def deny_hash_reads():
    # x86-64 read(fd,buffer,16384) is the driver hash-reader boundary.
    # Return EIO only there, preserving the earlier 8192-byte source scan.
    class Filter(C.Structure):
        _fields_ = [("code", C.c_ushort), ("jt", C.c_ubyte), ("jf", C.c_ubyte), ("k", C.c_uint32)]
    class Program(C.Structure):
        _fields_ = [("length", C.c_ushort), ("filter", C.POINTER(Filter))]
    instructions = (Filter*6)(Filter(0x20, 0, 0, 0), Filter(0x15, 0, 3, 0),
                              Filter(0x20, 0, 0, 32), Filter(0x15, 0, 1, 16384),
                              Filter(0x06, 0, 0, 0x50005), Filter(0x06, 0, 0, 0x7fff0000))
    program = Program(len(instructions), instructions)
    libc = C.CDLL(None, use_errno=True)
    if libc.prctl(38, 1, 0, 0, 0) or libc.prctl(22, 2, C.byref(program)):
        raise OSError(C.get_errno(), "cannot install test EIO filter")


def main():
    result = {"read_EIO": False, "file_kind_rejections": 0, "digest_mismatch": False,
              "EINTR_retry": "not run: strace unavailable", "short_reads": "not run: strace unavailable"}
    with tempfile.TemporaryDirectory(prefix="kru-r81-driver-") as td:
        work = Path(td)
        source = work/"source.kru"
        source.write_text("pub fn main()->i32 {assert_equal(21*2,42);ret 0}\n")
        output = work/"protected"
        output.write_bytes(b"PRESERVE")
        env = dict(os.environ, PATH="/missing/host/tools")
        env.pop("KRU_FUSED", None)
        cp = subprocess.run([ROOT/"kru", "build", source, output], env=env, preexec_fn=deny_hash_reads,
                            capture_output=True, timeout=5)
        assert cp.returncode == 78 and b"unable to read pinned file" in cp.stderr, cp
        assert output.read_bytes() == b"PRESERVE"
        result["read_EIO"] = True
        checkout = work/"checkout"
        checkout.mkdir()
        shutil.copy2(ROOT/"kru", checkout/"kru")
        shutil.copytree(ROOT/"compiler", checkout/"compiler")
        # No Bash CLI or external verifier is present in this checkout.
        for name in ["compiler/prebuilt/kru-fused74.elf", "compiler/frontend/source37.bundle.hex"]:
            pinned = checkout/name
            original = pinned.read_bytes()
            mode = pinned.stat().st_mode
            for kind in ["fifo", "directory", "symlink"]:
                pinned.unlink()
                if kind == "fifo":
                    os.mkfifo(pinned)
                elif kind == "directory":
                    pinned.mkdir()
                else:
                    pinned.symlink_to(ROOT/name)
                output.write_bytes(b"PRESERVE")
                cp = subprocess.run([checkout/"kru", "build", source, output], env=env, capture_output=True, timeout=5)
                assert cp.returncode == 78 and output.read_bytes() == b"PRESERVE", (name, kind, cp)
                assert b"kru:" in cp.stderr.lower(), cp
                if kind == "directory":
                    pinned.rmdir()
                else:
                    pinned.unlink()
                pinned.write_bytes(original)
                pinned.chmod(mode)
                result["file_kind_rejections"] += 1
            pinned.write_bytes(original+b"tampered")
            output.write_bytes(b"PRESERVE")
            cp = subprocess.run([checkout/"kru", "build", source, output], env=env, capture_output=True, timeout=5)
            assert cp.returncode == 78 and b"hash mismatch" in cp.stderr and output.read_bytes() == b"PRESERVE", cp
            pinned.write_bytes(original)
            result["digest_mismatch"] = True
        trace = shutil.which("strace")
        if trace:
            log = work/"reads.log"
            cp = subprocess.run([trace, "-e", "trace=read", "-o", log, ROOT/"kru", "fast-build", source, output],
                                capture_output=True, timeout=10)
            if cp.returncode != 0 and b"PTRACE_TRACEME: Operation not permitted" in cp.stderr:
                result["EINTR_retry"] = "blocked: sandbox denies ptrace; retry branch reviewed, not fault-injected"
            else:
                assert cp.returncode == 0, cp.stderr
                reads = [line for line in log.read_text().splitlines() if line.startswith("read(")]
                first_hash_read = next(i for i, line in enumerate(reads, 1) if re.search(r", 16384\)\s*=", line))
                cp = subprocess.run([trace, "-e", "trace=read", "-e", f"inject=read:error=EINTR:when={first_hash_read}",
                                     "-o", log, ROOT/"kru", "fast-build", source, output], capture_output=True, timeout=10)
                assert cp.returncode == 0 and "EINTR" in log.read_text() and "INJECTED" in log.read_text(), cp.stderr
                assert subprocess.run([output], capture_output=True, timeout=5).returncode == 0
                result["EINTR_retry"] = "pass: transient interruption of first hash read"
            # strace's syscall injection can alter return values but not the
            # bytes read; do not pretend that would test successful short reads.
            # Fragmented update tests cover all buffer seams independently.
            result["short_reads"] = "fragmented-input SHA oracle; no syscall-byte rewriting claimed"
    destination = ROOT/"docs/verification/r81/driver-failures.json"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(result, indent=2)+"\n")
    print("Driver failures PASS:", json.dumps(result))


if __name__ == "__main__":
    main()
