"""Exercise valid and deliberately altered replay receipts through the native CLI."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    args = parser.parse_args()
    cli = args.root.resolve() / "kru"
    env = dict(os.environ, PATH="/nonexistent")
    errors = []
    with tempfile.TemporaryDirectory(prefix="kru-ssa-replay-") as tmp:
        path = Path(tmp)
        source, receipt, machine = [path / n for n in ("case.kru", "case.fn", "case.machine")]

        def run(*command):
            return subprocess.run([cli, *command], env=env, capture_output=True, timeout=20)

        small = "pub fn main(x:u64)->u64 { ret x + 1u64 }\n"
        large = small + "".join(f"fn f{i}(x:u64)->u64 {{ ret x + {i}u64 }}\n" for i in range(80))
        cases = [(small, b"KRFN0150", 40), (large, b"KRFN0161", 32)]
        for program, magic, offset in cases:
            source.write_text(program)
            generated = run("typed-fnir", source, receipt)
            assert generated.returncode == 0, generated.stderr
            contents = bytearray(receipt.read_bytes())
            assert contents[:8] == magic, contents[:8]
            good = run("fnir-machine", receipt, machine)
            assert good.returncode == 0, good.stderr
            contents[offset] ^= 1
            receipt.write_bytes(contents)
            machine.write_bytes(b"previous")
            rejected = run("fnir-machine", receipt, machine)
            assert rejected.returncode != 0 and machine.read_bytes() == b"previous"
            if b"SSA replay digest mismatch" not in rejected.stderr:
                errors.append((magic.decode(), rejected.stderr.decode(errors="replace").strip()))
        source.write_text(small)
        assert run("typed-ssa", source, receipt).returncode == 0
        contents = bytearray(receipt.read_bytes())
        assert contents[:8] in (b"KRSSA059", b"KRSSA062"), contents[:8]
        contents[-1] ^= 1
        receipt.write_bytes(contents)
        rejected = run("ssa-machine", receipt, machine)
        assert rejected.returncode != 0 and machine.read_bytes() == b"previous"
        if b"SSA replay differs from the canonical reconstruction" not in rejected.stderr:
            errors.append(("canonical SSA", rejected.stderr.decode(errors="replace").strip()))
    for error in errors:
        print(error)
    if not errors:
        print("PASS: both FNIR digests and the canonical SSA witness reject alterations atomically")
    return bool(errors)


if __name__ == "__main__":
    raise SystemExit(main())
