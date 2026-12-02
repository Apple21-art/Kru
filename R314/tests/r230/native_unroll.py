#!/usr/bin/env python3
"""Execute and inspect the native scalar unroller on real wide output."""

import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
WIDE = Path(os.environ.get("KRU_R230_WIDE", ROOT / "kru-wide180")).resolve()
KERNEL = ROOT / "benchmarks/r229/workloads/runtime_loop.kru"


def build(source, output):
    subprocess.run([WIDE, source, output, "--ssa-cfg"], check=True, timeout=20)


def run(executable, data):
    result = subprocess.run([executable], input=data, capture_output=True, timeout=5)
    return result.returncode, result.stdout, result.stderr


def code(executable):
    return subprocess.check_output(
        ["objdump", "-D", "-b", "binary", "-mi386:x86-64",
         "--start-address=256", executable], text=True
    )


def main():
    with tempfile.TemporaryDirectory() as directory:
        temp = Path(directory)
        kernel = temp / "kernel"
        build(KERNEL, kernel)
        assert run(kernel, b"") == (44, b"", b"")
        instructions = code(kernel)
        assert len(re.findall(r"\bshl\s+\$0xd,", instructions)) == 2, \
            "a checked shift with a proven count should use two immediate-shift copies"
        assert len(re.findall(r"\bsar\s+\$0x11,", instructions)) == 2
        assert len(re.findall(r"\bshl\s+\$0x5,", instructions)) == 2

        source = temp / "checked.kru"
        executable = temp / "checked"
        source.write_text(
            "fn main()->i32 { let n:i32=getc(); let d:i32=getc(); "
            "var i:i32=0; var x:i32=7; "
            "while i<n { if (i&1)==0 { x=x*3+5; } else { x=x/d; } "
            "x=(x<<2)^i; i+=1; } ret x; }\n"
        )
        build(source, executable)
        assert len(re.findall(r"\bidiv\s+%ecx", code(executable))) == 2, \
            "the loop's checked division should have an independently relocated copy"
        assert run(executable, b"\x00\x00") == (7, b"", b"")
        assert run(executable, b"\x01\x00") == (104, b"", b"")
        assert run(executable, b"\x02\x00") == (101, b"", b"")
        for bound in (0, 1, 2, 3, 4, 7, 13, 32, 127, 255):
            for divisor in (1, 2, 7, 255):
                state = 7
                for index in range(bound):
                    if index % 2:
                        state = (abs(state) // divisor) * (-1 if state < 0 else 1)
                    else:
                        state = state * 3 + 5
                    state = ((state << 2) ^ index) & 0xffffffff
                    if state >= 0x80000000:
                        state -= 0x100000000
                assert run(executable, bytes((bound, divisor))) == (state & 255, b"", b"")

        # The count must still be materialized if another surviving record
        # reads it. Invalid narrow counts still use the checked scalar path.
        source.write_text(
            "fn main()->i32 { let x:i32=getc(); let k:i32=3; "
            "let y:i32=x<<k; ret y+k; }\n"
        )
        multiple_uses = temp / "multiple-uses"
        build(source, multiple_uses)
        assert run(multiple_uses, b"\x11") == (139, b"", b"")

        source.write_text(
            "fn mix(x:i8)->i8 {ret x<<8;} "
            "fn main()->i32 { if mix(7)==0 {ret 99;} ret 1; }\n"
        )
        invalid_width = temp / "invalid-width"
        build(source, invalid_width)
        assert run(invalid_width, b"") == (101, b"", b"")

        source.write_text(
            "fn main()->i32 { let n:i32=getc(); let m:i32=getc(); "
            "var i:i32=0; var x:i32=0; while i<n { var j:i32=0; "
            "while j<m { x=(x*3+j)<<7; x=x^i; j+=1; } i+=1; } "
            "ret x; }\n"
        )
        nested = temp / "nested"
        build(source, nested)
        assert len(re.findall(r"\bshl\s+\$0x7,", code(nested))) == 2, \
            "the innermost loop should duplicate without cloning the outer latch"
        for outer, inner in ((0, 6), (1, 1), (2, 4), (3, 2), (5, 3), (7, 9)):
            state = 0
            for i in range(outer):
                for j in range(inner):
                    state = (((state * 3 + j) << 7) ^ i) & 0xffffffff
            assert run(nested, bytes((outer, inner))) == (state & 255, b"", b"")

    print("R230 native scalar unroll: repeated code, dynamic trip counts and exact trap parity passed")


if __name__ == "__main__":
    main()
