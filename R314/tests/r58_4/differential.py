#!/usr/bin/env python3
"""Optional offline randomized native differential test; never a Kru build dependency.

Requires the native compiler stages pinned in compiler/pins.sh.
Exercises 32 functions, a high-index callee, mixed i32/u32/i64 argument values,
loops and deterministic generated ELF execution with a Python arithmetic oracle.
"""
from pathlib import Path
from random import Random
from subprocess import run
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
RNG = Random(0x584034)


def checked(cmd, **kwargs):
    return run(cmd, cwd=ROOT, capture_output=True, **kwargs)

with TemporaryDirectory(prefix="kru-r584-differential-") as temp:
    folder = Path(temp)
    source = folder / "case.kru"
    binary = folder / "case.elf"
    for case in range(96):
        selected = RNG.randint(1, 31)
        initial = RNG.randrange(0, 10_000)
        steps = RNG.randrange(0, 15)
        bonus = RNG.randrange(0, 10_000)
        funcs = []
        for index in range(1, 32):
            if index == selected:
                funcs.append(
                    f"fn f{index}(x:i64,n:u32,b:i32)->i64{{"
                    "var v:=x;var i:=0u32;"
                    "while i<n{v+=1i64;i+=1u32}"
                    "ret v+cast<i64>(b)}"
                )
            else:
                funcs.append(f"fn f{index}()->i32{{ret {index}}}")
        funcs.insert(RNG.randrange(33),
            f"pub fn main()->i32{{"
            f"let z:=f{selected}({initial}i64,{steps}u32,{bonus}i32);"
            "ret cast<i32>(z%251i64)}")
        source.write_text("\n".join(funcs) + "\n")
        compiled = checked(["./kru", "build", str(source), str(binary)])
        if compiled.returncode:
            raise AssertionError((case, "compile", compiled.stderr.decode()))
        executed = checked([str(binary)])
        expected = (initial + steps + bonus) % 251
        if executed.returncode != expected:
            raise AssertionError((case, expected, executed.returncode, executed.stderr.decode()))
print("R58.4 differential PASS: 96 seeded 32-function native CLI programs")
