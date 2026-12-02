"""Preserve the source location of semantic errors through native compilation."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
PREFIX = "fn need(x:u32)->u32 { ret x }\npub fn main(a:u32)->u32 {\n"
CASES = [
    ("    ret 1u64\n", "3:9", "return type mismatch"),
    ("    var x := a\n    x = 1u64\n    ret x\n", "4:9", "assignment type mismatch"),
    ("    ret a << 1u64\n", "3:11", "type mismatch"),
    ("    ret a & 1u64\n", "3:11", "type mismatch"),
    ("    ret need(1u64)\n", "3:14", "argument type mismatch"),
    ("    ret need()\n", "3:14", "argument count mismatch"),
    ("    ret need(a, a)\n", "3:17", "argument count mismatch"),
    ("    ret missing\n", "3:9", "undefined variable"),
    ("    ret missing(a)\n", "3:9", "undefined function"),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    env = dict(os.environ, PATH="/nonexistent")
    failures = []
    with tempfile.TemporaryDirectory(prefix="kru-source-diagnostics-") as tmp:
        source, out = Path(tmp)/"input.kru", Path(tmp)/"out"
        for body, location, reason in CASES:
            source.write_text(PREFIX + body + "}\n")
            for mode in ("typed-hir", "fast-build"):
                out.write_bytes(b"previous")
                run = subprocess.run([args.root.resolve()/"kru", mode, source, out],
                                     env=env, capture_output=True, timeout=10)
                assert run.returncode != 0 and out.read_bytes() == b"previous"
                stderr = run.stderr.decode(errors="replace").strip()
                if f"at {location} (" not in stderr or reason not in stderr:
                    failures.append((mode, location, reason, stderr))
    for failure in failures:
        print(failure)
    print(f"{2*len(CASES) - len(failures)}/{2*len(CASES)} precise semantic errors")
    return bool(failures)


if __name__ == "__main__":
    raise SystemExit(main())
