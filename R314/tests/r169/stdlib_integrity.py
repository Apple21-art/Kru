"""Check authentication of the private stdlib bytes consumed by the resolver."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    environment = dict(os.environ, PATH="/nonexistent")
    environment.pop("KRU_DEV_STDLIB", None)
    with tempfile.TemporaryDirectory(prefix="kru-stdlib-integrity-") as directory:
        directory = Path(directory)
        root = directory/"install"
        source = directory/"check.kru"
        out = directory/"program"
        shutil.copytree(args.root, root, ignore=shutil.ignore_patterns("build", "__pycache__"))
        cli = root/"kru"
        source.write_text("""use std::math::real160::bits as bits;
pub fn main()->i32 {
    if bits::abs(13838435755002691584u64) == 4615063718147915776u64 { ret 0 }
    ret 7
}
""")

        def build(mode, dev=False):
            env = dict(environment, KRU_DEV_STDLIB="1") if dev else environment
            return subprocess.run([cli, mode, source, out], env=env, capture_output=True, timeout=10)

        unused = root/"stdlib/math/real160/hyperbolic.kru"
        unused.write_text(unused.read_text()+"\n// altered unused module\n")
        for mode in ("fast-build", "build"):
            good = build(mode)
            assert good.returncode == 0, good.stderr
            assert subprocess.run([out], env=environment).returncode == 0
        selected = root/"stdlib/math/real160/bits.kru"
        original = selected.read_text()
        assert original.count("ret x & 9223372036854775807u64") == 1
        selected.write_text(original.replace("ret x & 9223372036854775807u64", "ret 0u64"))
        for mode in ("fast-build", "build"):
            out.write_bytes(b"previous output")
            bad = build(mode)
            assert bad.returncode != 0 and b"stdlib snapshot SHA-256 pin mismatch" in bad.stderr
            assert out.read_bytes() == b"previous output"
            dev = build(mode, True)
            assert dev.returncode == 0, dev.stderr
            assert subprocess.run([out], env=environment).returncode == 7
        selected.write_text(original)
        added = root/"stdlib/math/unpinned.kru"
        added.write_text("fn math::unpinned::x()->i32 { ret 0 }\n")
        source.write_text("use std::math::unpinned;\npub fn main()->i32 { ret math::unpinned::x() }\n")
        out.write_bytes(b"previous")
        rejected = build("fast-build")
        assert rejected.returncode != 0 and b"stdlib snapshot SHA-256 pin mismatch" in rejected.stderr
        assert out.read_bytes() == b"previous"
    print("PASS: used stdlib edits and unpinned additions fail atomically, unused edits are outside selection, explicit development mode works")


if __name__ == "__main__":
    main()
