#!/usr/bin/env python3
"""Exercise direct integer condition branches and alternate edges in native ELFs."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
COMPILER = Path(os.environ.get("KRU_R230_BIN", ROOT / "kru-wide180")).resolve()
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tests/r228"))
from entry_packet import encode_packet


def compile_program(source, output, *flags):
    subprocess.run([COMPILER, source, output, *flags], check=True, timeout=5)


def execute(program, expected, data=b""):
    result = subprocess.run([program], input=data, capture_output=True, timeout=5)
    assert (result.returncode, result.stdout, result.stderr) == (expected, b"", b"")


def instructions(program):
    disassembly = subprocess.check_output([
        "objdump", "-D", "-b", "binary", "-m", "i386:x86-64", "-Mintel",
        "--start-address=256", program,
    ], text=True)
    return set(re.findall(r"^\s*[0-9a-f]+:\s+(?:[0-9a-f]{2}\s+)+([a-z][a-z0-9]*)",
                          disassembly, re.MULTILINE))


def check_condition(directory, tag, operator, pairs, branch):
    source = directory / f"{branch}.kru"
    output = directory / f"{branch}.elf"
    scalar = directory / f"{branch}-scalar.elf"
    first, second = (f"test({a},{b})" for a, b in pairs)
    source.write_text(f"""
fn test(a:{tag},b:{tag})->i32 {{
    var flag:bool=a{operator}b;
    if flag {{ret 23;}}
    ret 73;
}}
fn main()->i32 {{ret {first}*2+{second};}}
""")
    compile_program(source, output)
    execute(output, 119)
    assert branch in instructions(output), f"expected direct {tag} {operator} branch ({branch})"
    compile_program(source, scalar, "--scalar-loops")
    execute(scalar, 119)
    assert branch not in instructions(scalar)


def check_alternate_edge(directory, through_copy):
    source = directory / f"alternate-{through_copy}.krmach"
    output = directory / f"alternate-{through_copy}.elf"
    # The zero-input edge jumps around the comparison. That path already
    # initialized the condition to true. Neither the copy nor its consumer
    # can assume they arrived from the comparison.
    copy = [(11, 2, 1, 0, 0)] if through_copy else []
    source.write_bytes(encode_packet([
        (43, 0, 0, 0, 0),
        (1, 1, 0, 0, 1),
        (8, 0, 0, 0, 4),
        (12, 1, 1, 0, 0),
        *copy,
        (8, 0, 2 if through_copy else 1, 0, 7 + len(copy)),
        (1, 3, 0, 0, 67),
        (6, 3, 0, 0, 0),
        (1, 3, 0, 0, 91),
        (6, 3, 0, 0, 0),
    ], [1, 1, 1, 1]))
    compile_program(source, output)
    for value, expected in ((0, 67), (1, 91), (2, 67)):
        execute(output, expected, bytes([value]))
    assert "jge" not in instructions(output), "direct target may not use predecessor flags"


def main():
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder)
        check_alternate_edge(path, through_copy=False)
        check_alternate_edge(path, through_copy=True)
        check_condition(path, "i32", "==", [(3, 3), (4, 5)], "jne")
        check_condition(path, "i64", "<", [(-3, 1), (4, -1)], "jge")
        check_condition(path, "u64", "<", [(0, 9), (11, 1)], "jae")
    print("R230 direct comparison branches: equality, signed/unsigned ordering and alternate edges passed")


if __name__ == "__main__":
    main()
