#!/usr/bin/env python3
"""Differential tests for overlapping views and owned roots across calls."""
from pathlib import Path
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
PROGRAM = """
fn effect(a:buffer,b:buffer,x:i32)->i32 {
    var v:i32=x;
    while v>0 {
        var b0:i32=b[0]; var a2:i32=a[2];
        if (v&1)==0 { b[0]=a2+v; } else { a[2]=b0-v; }
        v-=1;
    }
    ret b[0];
}
fn main()->i32 {
    own a:buffer=buf(8); let b:buffer=subbuf(a,2,4);
    own c:buffer=buf(8); let d:buffer=subbuf(c,2,4);
    var x:i32=getc(); var result:i32=0;
"""


def generate(seed):
    rng = random.Random(seed)
    body = []
    for _ in range(rng.randrange(4, 15)):
        target = rng.choice(("a", "b", "c", "d"))
        kind = rng.randrange(4)
        if kind == 0:
            offset, constant = rng.randrange(4), rng.randrange(250)
            body.append(f"{target}[{offset}]=x+{constant};")
        elif kind == 1:
            offset, mask = rng.randrange(4), rng.choice((1, 2, 4, 7))
            body.append(f"if (x&{mask})==0 {{result+={target}[{offset}];}}"
                        f"else {{result-={target}[{offset}];}}")
        elif kind == 2:
            args = rng.choice(("a,b", "a,d", "c,b", "c,d"))
            body.append(f"result+=effect({args},x&7);")
        else:
            body.append(f"x=x^{rng.randrange(250)};")
    return PROGRAM+"\n".join(body)+"\nret result;}\n"


def main():
    with tempfile.TemporaryDirectory() as tmp:
        src, old, new = (Path(tmp)/name for name in ("program.kru", "old", "new"))
        for seed in range(700):
            src.write_text(generate(seed))
            for compiler, output, flags in (
                (ROOT/"tests/r227/reference-r226-wide", old, ()),
                (ROOT/"kru-wide180", new, ("--ssa-cfg",)),
            ):
                output.unlink(missing_ok=True)
                subprocess.run((compiler, src, output, *flags), check=True, timeout=5)
            for value in (0, 1, 16, 255):
                ref, actual = (subprocess.run((elf,), input=bytes([value]),
                                              capture_output=True, timeout=5)
                               for elf in (old, new))
                assert (ref.returncode, ref.stdout, ref.stderr) == (
                    actual.returncode, actual.stdout, actual.stderr), (seed, value)
    print("R228 memory oracle: 2,800 owned-buffer and overlapping-view executions matched R226")


if __name__ == "__main__":
    main()
