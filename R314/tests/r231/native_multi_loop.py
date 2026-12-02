#!/usr/bin/env python3
"""R231 native scheduling: multiple independent SIMD and scalar-unroll loops.

These are black-box source/packet compatibility and scalar-equivalence checks.
The compiler under test is an assembly ELF; this file is only a test oracle.
"""
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
WIDE = Path(os.environ.get("KRU_R231_BIN", ROOT / "kru-wide180")).resolve()

THREE_LOOPS = """
fn main()->i32 {
    let a:buffer=buf(161);
    let b:buffer=buf(161);
    let n:i32=getc();
    let v:i32=getc();
    for i in 0..n { a[i]=v; }
    for j in 0..n { b[j]=a[j]; }
    var sum:i32=0;
    for k in 0..n { sum+=b[k]; }
    ret sum;
}
"""

TWO_UNROLLS = """
fn main()->i32 {
    let n:i32=getc(); let m:i32=getc();
    var a:i32=1; var b:i32=2;
    var i:i32=0;
    while i<n { a=(a*3+7)<<5; a=a^i; i+=1; }
    var j:i32=0;
    while j<m { b=(b*5+13)<<4; b=b^j; j+=1; }
    ret a+b;
}
"""

# Verify that a non-vectorizable loop between recognized candidates does not
# cause a missed activation, nor is its body duplicated accidentally.
MIXED = """
fn main()->i32 {
    let b:buffer=buf(151); let n:i32=getc(); let v:i32=getc();
    for i in 0..n { b[i]=v; }
    var state:i32=3;
    for j in 0..n { state=state*17+j; }
    var sum:i32=0;
    for k in 0..n { sum+=b[k]; }
    ret sum+state;
}
"""


def compile_program(source, dest, *options):
    subprocess.run([WIDE, source, dest, "--ssa-cfg", *options],
                   check=True, timeout=15)


def disassemble(path):
    return subprocess.check_output(
        ["objdump", "-D", "-b", "binary", "-m", "i386:x86-64",
         "-Mintel", "--start-address=256", path], text=True)


def execute(path, inp):
    p = subprocess.run([path], input=inp, capture_output=True, timeout=5)
    return p.returncode, p.stdout, p.stderr


def check_three_loops(directory):
    src, opt, plain = (directory / name for name in
                       ("multi.kru", "multi-opt.elf", "multi-plain.elf"))
    src.write_text(THREE_LOOPS)
    compile_program(src, opt, "--baseline")
    compile_program(src, plain, "--scalar-loops", "--baseline")
    assembly = disassemble(opt)
    assert "punpcklbw" in assembly and "psadbw" in assembly, \
        "first and third loops must both vectorize in one function"
    assert re.search(r"\bmovdqu\s+xmm\d+,XMMWORD PTR \[rsi", assembly), \
        "the intervening copy loop must also vectorize"
    for n in (0, 1, 15, 16, 31, 32, 33, 47, 63, 64, 95, 127, 128, 159, 160, 161, 162, 200, 255):
        for v in (0, 1, 7, 63, 127, 255):
            inp = bytes((n, v))
            expected = ((n*v)&255, b"", b"") if n <= 161 else (101, b"", b"")
            for binary in (opt, plain):
                result = execute(binary, inp)
                assert result == expected, (n, v, binary, result, expected)
    # Native public-driver hash pin and typed Machine source replay parity.
    public, packet, replay = (directory / name for name in
                               ("multi-public.elf", "multi.krmach", "multi-replay.elf"))
    subprocess.run([ROOT / "kru", "wide-build", src, public, "--baseline"],
                   check=True, timeout=15)
    assert public.read_bytes() == opt.read_bytes(), "driver/native output parity"
    subprocess.run([ROOT / "kru", "emit-ssa-machine", src, packet],
                   check=True, timeout=15)
    subprocess.run([ROOT / "kru", "wide-build", packet, replay, "--baseline"],
                   check=True, timeout=15)
    assert replay.read_bytes() == opt.read_bytes(), "source/typed Machine replay parity"
    return len(assembly)


def check_unroll(directory):
    src, opt, plain = (directory / name for name in
                       ("unroll.kru", "unroll-opt.elf", "unroll-plain.elf"))
    src.write_text(TWO_UNROLLS)
    compile_program(src, opt)
    compile_program(src, plain, "--scalar-loops")
    def att(binary):
        return subprocess.check_output(
            ["objdump", "-D", "-b", "binary", "-m", "i386:x86-64",
             "--start-address=256", binary], text=True)
    code, baseline = att(opt), att(plain)
    for count in (4, 5):
        assert len(re.findall(r"\bshl\s+\$0x" + str(count) + r",", code)) == 2, \
            ("two independently duplicated scalar loops", count)
        assert not re.search(r"\bshl\s+\$0x" + str(count) + r",", baseline), \
            "scalar mode must bypass immediate specialization"
    for n in (0, 1, 2, 3, 4, 7, 16, 31, 63, 127, 255):
        for m in (0, 1, 3, 5, 9, 32, 128, 255):
            inp = bytes((n,m))
            assert execute(opt, inp) == execute(plain, inp), (n,m)


def check_mixed(directory):
    src, opt, plain = (directory / name for name in
                       ("mixed.kru", "mixed-opt.elf", "mixed-plain.elf"))
    src.write_text(MIXED)
    compile_program(src, opt)
    compile_program(src, plain, "--scalar-loops")
    assembly = disassemble(opt)
    assert "punpcklbw" in assembly and "psadbw" in assembly, \
        "an ineligible loop must not discard two independent vector candidates"
    for n in (0, 1, 31, 32, 33, 64, 127, 151, 152, 255):
        for v in (0, 7, 64, 255):
            inp=bytes((n,v))
            assert execute(opt, inp) == execute(plain, inp), (n,v)


def check_schedule_capacity(directory):
    for number in (1, 8, 15, 16, 20):
        src, opt, plain = (directory / f"cap-{number}{ext}" for ext in
                           (".kru", "-opt.elf", "-plain.elf"))
        src.write_text("fn main()->i32 {let a:buffer=buf(161); "
                       "let n:i32=getc();let v:i32=getc();\n"
                       + "for i in 0..n {a[i]=v;}\n"*number
                       + "var sum:i32=0;for j in 0..n {sum+=a[j];}ret sum;}\n")
        compile_program(src, opt)
        compile_program(src, plain, "--scalar-loops")
        code = disassemble(opt)
        # R232 raises the 16-edge bound to 64; R233 keeps the capacity.
        # The original R231
        # conformance check remains valid for its own release.
        limit = 64 if (ROOT / "VERSION").read_text().strip() in ("R232", "R233", "R234", "R235", "R236", "R237", "R238") else 16
        if number + 1 <= limit:
            assert "psadbw" in code and "movdqu" in code, \
                ("eligible disjoint loops should vectorize", number)
        else:
            assert "psadbw" not in code, \
                ("over-cap candidates must safely fall back to scalar", number)
        for n in (0, 31, 32, 33, 64, 127, 161, 162, 255):
            for value in (0, 7, 128, 255):
                data = bytes((n, value))
                assert execute(opt, data) == execute(plain, data), (number,n,value)


def check_nested(directory):
    src, opt, plain = (directory / name for name in
                       ("nested.kru", "nested-opt.elf", "nested-plain.elf"))
    src.write_text("fn main()->i32 {let a:buffer=buf(161); let n:i32=getc(); "
                   "let v:i32=getc(); for i in 0..n {a[i]=v;} "
                   "var sum:i32=0; for outer in 0..3 { "
                   "for inner in 0..n {sum+=a[inner];} } "
                   "for j in 0..n {a[j]=v;} ret sum; }\n")
    compile_program(src, opt)
    compile_program(src, plain, "--scalar-loops")
    for n in (0, 1, 31, 32, 33, 64, 127, 161, 162, 255):
        for value in (0, 7, 128, 255):
            data=bytes((n,value))
            assert execute(opt,data)==execute(plain,data),(n,value)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="kru-r231-") as d:
        folder=Path(d)
        size=check_three_loops(folder)
        check_unroll(folder)
        check_mixed(folder)
        check_schedule_capacity(folder)
        check_nested(folder)
    limit = 64 if (ROOT / "VERSION").read_text().strip() in ("R232", "R233", "R234", "R235", "R236", "R237", "R238") else 16
    print("R231/R232: three vector loops, dual unrolling, mixed/nested loops, "
          f"{limit}-backedge SIMD cap/fallback, tails/traps and public/packet parity PASS")
