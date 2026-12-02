#!/usr/bin/env python3
"""Compiler regressions exposed by the integer library; development only."""
from pathlib import Path
import os
import ctypes as C
import shutil
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def run(*args, **kwargs):
    return subprocess.run(args, capture_output=True, timeout=20, **kwargs)


def cast_returns(work):
    for target in ("u32", "u64"):
        src = work / "cast.kru"
        src.write_text(f"fn convert(a:i32)->{target} {{ret cast<{target}>(a)}}\n"
                       f"pub fn main()->i32 {{assert_equal(convert(42i32),42{target});ret 0}}\n")
        out = work / "cast.elf"
        cp = run(ROOT / "kru", "build", src, out, env=dict(os.environ, KRU_FUSED="0"))
        assert cp.returncode == 0, (target, "valid checked cast rejected", cp.stderr)
        assert run(out).returncode == 0
        machine = work / "cast.mach"
        cp = run(ROOT / "kru", "typed-machine", src, machine)
        assert cp.returncode == 0, cp.stderr
        data = machine.read_bytes()
        nf, ni = struct.unpack_from("<II", data, 8)
        core = 16 + nf*8
        witness = core + ni*8 + 16
        traps = []
        for fn in range(nf):
            first, count = struct.unpack_from("<HH", data, 16+fn*8)
            tags = witness + fn*273 + 17
            for i in range(max(2, first), first+count):
                record = core+i*8
                if (data[record] == 17
                        and data[core+(i-1)*8] == data[core+(i-2)*8] == 1
                        and data[tags+data[record+1]] != data[tags+data[record+2]]):
                    traps.append(i)
        assert traps, "fixture lost checked-cast panic witness"
        # The new exception must allow only exact zero/zero panic stubs.
        # A nonzero numerator/divisor, wrong operand link or wrong RET is invalid.
        start = core + traps[0]*8
        mutations = [(start-16+4, 1), (start-8+4, 1),
                     (start+2, 254), (start+8+1, 254)]
        for offset, value in mutations:
            malformed = bytearray(data)
            malformed[offset] = value
            bad = work / "bad.mach"
            bad.write_bytes(malformed)
            out.write_bytes(b"PRESERVE")
            cp = run(ROOT / "kru", "machine-build", bad, out)
            assert cp.returncode != 0 and out.read_bytes() == b"PRESERVE", (target, offset, cp.stderr)
        src.write_text(f"fn convert(a:i32)->{target} {{ret cast<{target}>(a)}}\n"
                       f"pub fn main()->i32 {{let bad := convert(-1i32);ret 0}}\n")
        cp = run(ROOT / "kru", "build", src, out)
        assert cp.returncode == 0, cp.stderr
        cp = run(out)
        assert cp.returncode == 101 and b"kru:" in cp.stderr, cp
    print("PASS signed i32 cast into unsigned return ABI; 8 malformed trap mutations rejected; negative casts panic")


def hash_without_kernel(work):
    # Force AF_ALG setup denial even on unrestricted hosts. Only this child
    # process receives the seccomp filter; production uses no Python or filter.
    def deny_kernel_hash():
        class Filter(C.Structure):
            _fields_ = [("code", C.c_ushort), ("jt", C.c_ubyte),
                        ("jf", C.c_ubyte), ("k", C.c_uint32)]
        class Program(C.Structure):
            _fields_ = [("length", C.c_ushort), ("filter", C.POINTER(Filter))]
        instructions = (Filter * 6)(
            Filter(0x20, 0, 0, 0),       # syscall number
            Filter(0x15, 0, 3, 41),      # x86-64 socket
            Filter(0x20, 0, 0, 16),      # first syscall argument
            Filter(0x15, 0, 1, 38),      # AF_ALG
            Filter(0x06, 0, 0, 0x50001), # ERRNO(EPERM)
            Filter(0x06, 0, 0, 0x7fff0000))
        program = Program(len(instructions), instructions)
        libc = C.CDLL(None, use_errno=True)
        if libc.prctl(38, 1, 0, 0, 0) or libc.prctl(22, 2, C.byref(program)):
            raise OSError(C.get_errno(), "cannot install test seccomp filter")

    src = work / "native.kru"
    src.write_text("pub fn main()->i32 {assert_equal(21*2,42);ret 0}\n")
    env = dict(os.environ)
    env.pop("KRU_FUSED", None)
    env["PATH"] = "/missing/host/tools"
    for mode in ("fast-build", "build", "object"):
        cp = run(ROOT / "kru", mode, src, work / mode, env=env, preexec_fn=deny_kernel_hash)
        assert cp.returncode == 0, (mode, "verified hash path unavailable", cp.stderr)
        if mode != "object":
            assert run(work / mode).returncode == 0
    checkout = work / "checkout"
    checkout.mkdir()
    for name in ("kru", "VERSION"):
        shutil.copy2(ROOT / name, checkout / name)
    for name in ("compiler", "tools", "stdlib"):
        shutil.copytree(ROOT / name, checkout / name)
    protected = work / "protected"
    pins = ("compiler/prebuilt/kru-fused74.elf", "compiler/frontend/source37.bundle.hex",
            "compiler/ssa/ssa37.bundle.hex", "compiler/machine/machine37.bundle.hex",
            "compiler/prebuilt/kru-elf-object34.elf", "compiler/object/elf-object34.bundle.hex",
            "compiler/prebuilt/kru-elf-link37.elf", "compiler/link/elf-link37.bundle.hex")
    for name in pins:
        target = checkout / name
        original = target.read_bytes()
        target.write_bytes(original + b"tamper")
        protected.write_bytes(b"PRESERVE")
        cp = run(checkout / "kru", "build", src, protected, env=env, preexec_fn=deny_kernel_hash)
        assert cp.returncode != 0 and protected.read_bytes() == b"PRESERVE", name
        target.write_bytes(original)
    protected.write_bytes(b"PRESERVE")
    cp = run(ROOT / "kru", "build", src, protected, env=dict(env, PATH="/missing/host/tools"),
             preexec_fn=deny_kernel_hash)
    assert cp.returncode == 0 and run(protected).returncode == 0, cp
    print("PASS forced kernel-hash denial and absent host tools: direct/linked/object builds; all 8 pin tampers reject atomically")


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--case", choices=("cast", "hash", "all"), default="all")
    opts = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="kru-r80-regressions-") as td:
        work = Path(td)
        if opts.case in ("cast", "all"):
            cast_returns(work)
        if opts.case in ("hash", "all"):
            hash_without_kernel(work)
