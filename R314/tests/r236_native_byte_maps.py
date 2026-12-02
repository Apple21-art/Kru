#!/usr/bin/env python3
"""R236 mandatory *instruction*-checked SSE2 byte maps and scalar equivalence.

Only the test harness uses Python; the Kru compiler and generated executables
are x86-64 ELF machine code. Supports KRU_R236_BIN to test a candidate compiler.
"""
from __future__ import annotations
import os
from pathlib import Path
import random
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
WIDE = Path(os.environ.get("KRU_R236_BIN", ROOT / "kru-wide180")).resolve()
OPS = {"&": "pand", "^": "pxor", "|": "por"}


def compile_one(source: Path, output: Path, *flags: str) -> None:
    subprocess.run([str(WIDE), str(source), str(output), "--ssa-cfg", *flags],
                   check=True, timeout=20, capture_output=True)


def disassemble(path: Path) -> str:
    return subprocess.check_output(
        ["objdump", "-D", "-b", "binary", "-m", "i386:x86-64", "-M", "intel",
         "--start-address=256", str(path)], text=True, timeout=10)


def execute(path: Path, inp: bytes) -> tuple[int, bytes, bytes]:
    p = subprocess.run([str(path)], input=inp, capture_output=True, timeout=3)
    return (p.returncode, p.stdout, p.stderr)


def source_for(expr: str, *, mask_source="getc()") -> str:
    return f"""
fn map(dst:buffer,src:buffer,n:i32,start:i32,mask:i32)->i32 {{
  for i in start..n {{dst[i]={expr};}}
  ret n;
}}
fn main()->i32 {{
  let data:buffer=buf(180); let other:buffer=buf(180);
  let read:i32=readbuf(data,180);
  let n:i32=getc(); let start:i32=getc()-1;
  let mask:i32={mask_source}; let mode:i32=getc();
  var src:buffer=subbuf(data,1,129);
  var dst:buffer=subbuf(other,3,129);
  if mode==1 {{dst=subbuf(data,5,129);}}
  if mode==2 {{src=subbuf(data,5,129);dst=subbuf(data,1,129);}}
  if mode==3 {{dst=src;}}
  let done:i32=map(dst,src,n,start,mask);
  let out:i32=writebuf(dst,129);
  ret done;
}}
"""


def assert_simd(binary: Path, mnemonic: str) -> None:
    asm = disassemble(binary)
    assert re.search(r"\b" + mnemonic + r"\s+xmm[01],xmm7\b", asm), \
        ("missing vectorized byte-map instruction", mnemonic, binary)
    assert len(re.findall(r"\bmovdqu\b", asm)) >= 4, ("missing vector load/store", binary)


def main() -> None:
    rng = random.Random(236)
    tested = 0
    variants = [
        ("and_dyn", "src[i]&mask", "pand"),
        ("xor_dyn", "src[i]^mask", "pxor"),
        ("or_dyn", "src[i]|mask", "por"),
        ("xor_rev", "mask^src[i]", "pxor"),
        ("and_literal", "src[i]&255", "pand"),
        ("xor_literal", "src[i]^127", "pxor"),
        ("or_literal", "src[i]|64", "por"),
    ]
    with tempfile.TemporaryDirectory(prefix="kru-r236-maps-") as td:
        t = Path(td)
        for stem, expression, mnemonic in variants:
            source = t / (stem + ".kru")
            opt = t / (stem + "-opt.elf")
            scalar = t / (stem + "-scalar.elf")
            source.write_text(source_for(expression))
            compile_one(source, opt, "--baseline")
            compile_one(source, scalar, "--scalar-loops")
            assert_simd(opt, mnemonic)
            assert not re.search(r"\b" + mnemonic + r"\s+xmm[01],xmm7\b",
                                 disassemble(scalar)), "scalar mode emitted map SIMD"
            for n in (0, 1, 15, 31, 32, 33, 63, 64, 127, 129, 130):
                for start in (-1, 0, 1, 31, 129):
                    for mask in (0, 1, 31, 127, 255):
                        for mode in (0, 1, 2, 3):
                            data = bytes(rng.randrange(256) for _ in range(180))
                            inp = data + bytes((n, start + 1, mask, mode))
                            left = execute(opt, inp)
                            right = execute(scalar, inp)
                            assert left == right, (stem, n, start, mask, mode, left, right)
                            if start >= n:
                                assert left[0] != 101, ("zero-trip loop unexpectedly trapped", stem,n,start,mask,mode,left)
                            tested += 1
        # Test mask 256 and -1 using an extra runtime adjustment. A mask
        # outside 0..255 must not be blindly converted to a vector byte.
        for idx, adjustment in enumerate(("getc()+1", "getc()-1")):
            src = t / ("mask-range-" + str(idx) + ".kru")
            opt = t / ("range-opt-" + str(idx) + ".elf")
            scalar = t / ("range-scalar-" + str(idx) + ".elf")
            src.write_text(source_for("src[i]^mask", mask_source=adjustment))
            compile_one(src, opt, "--baseline")
            compile_one(src, scalar, "--scalar-loops")
            assert_simd(opt, "pxor")
            for n in (0, 1, 32, 64, 129, 130):
                for val in (0, 1, 254, 255):
                    for mode in (0, 1, 2, 3):
                        inp = bytes(range(180)) + bytes((n, 1, val, mode))
                        assert execute(opt, inp) == execute(scalar, inp), \
                            ("mask range", adjustment, n, val, mode)
                        tested += 1
        # Explicit optimization-off baseline: behavior stays identical.
        sample = t / "xor_dyn.kru"
        disabled = t / "disabled.elf"
        compile_one(sample, disabled, "--no-vector")
        assert not re.search(r"\bpxor\s+xmm[01],xmm7\b", disassemble(disabled))
        assert execute(disabled, bytes(range(180)) + bytes((128, 1, 42, 0))) == \
            execute(t / "xor_dyn-scalar.elf", bytes(range(180)) + bytes((128, 1, 42, 0)))
    print(f"R236 SIMD AND/XOR/OR + inline/reversed masks: {tested} optimized/scalar cases passed")


if __name__ == "__main__":
    main()
