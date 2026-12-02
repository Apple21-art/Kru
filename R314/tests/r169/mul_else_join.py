"""A conditional predecessor's multiply cannot be reused at a join."""
import argparse
from pathlib import Path
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def program(kind, swapped, reverse):
    left, right = ("b", "a") if swapped else ("a", "b")
    then = "a * b" if reverse else "a + b"
    other = "a + b" if reverse else "a * b"
    first, second = (30, 23) if reverse else (23, 30)
    suffix = "" if kind == "i32" else kind
    return f"""
fn probe(c:{kind},a:{kind},b:{kind})->{kind} {{
    var z := 0{suffix}
    if c != 0{suffix} {{ z = {then} }} else {{ z = {other} }}
    ret z + ({left} * {right})
}}
pub fn main(x:{kind})->i32 {{
    assert_equal(probe(x,3{suffix},5{suffix}),{first}{suffix})
    assert_equal(probe(0{suffix},3{suffix},5{suffix}),{second}{suffix})
    ret 0
}}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    cli = args.root.resolve() / "kru"
    env = dict(os.environ, PATH="/nonexistent")
    failures = []
    count = 0
    with tempfile.TemporaryDirectory(prefix="kru-mul-join-") as temp:
        directory = Path(temp)
        source, exe = directory / "case.kru", directory / "program"
        for kind in ("i32", "u32", "i64", "u64"):
            for swapped, reverse in ((False, False), (True, False), (False, True)):
                source.write_text(program(kind, swapped, reverse))
                for mode in ("fast-build", "build"):
                    built = subprocess.run([cli, mode, source, exe], env=env, capture_output=True, timeout=10)
                    if built.returncode:
                        failures.append((kind, swapped, reverse, mode, built.stderr.decode().strip()))
                        continue
                    subprocess.run([exe], env=env, check=True, timeout=5)
                    count += 1
    for error in failures:
        print(error)
    print(f"{count} successful compiled branch/multiply controls, {len(failures)} rejections")
    return bool(failures)


if __name__ == "__main__":
    raise SystemExit(main())
