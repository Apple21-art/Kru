#!/usr/bin/env python3
"""Development-only native budget and wrong-join controls. Does not mutate release files."""
from pathlib import Path
import json
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def main():
    ledger = (ROOT/"compiler/ssa/ssa37.S").read_text()
    module = (ROOT/"compiler/ssa/cfg_bricks.S").read_text()
    results = {}
    with tempfile.TemporaryDirectory(prefix="kru-r82-controls-") as td:
        folder = Path(td)
        variants = {
            "budget_fallback": module.replace("cmp dword ptr [rip+gb_rounds],1024", "cmp dword ptr [rip+gb_rounds],1"),
            "wrong_join": module.replace("mov al,3                        /* conflicting initialized values */",
                                         "mov al,1                        /* deliberately UNSOUND join */")}
        for name, text in variants.items():
            assert text != module, name
            piece = folder/(name+".S")
            piece.write_text(text)
            source = folder/(name+"-stage.S")
            source.write_text(ledger.replace('.include "compiler/ssa/cfg_bricks.S"', f'.include "{piece}"'))
            obj = folder/(name+".o")
            exe = folder/(name+".elf")
            subprocess.run(["as", "--64", "-o", obj, source], check=True, capture_output=True)
            subprocess.run(["ld", "-pie", "--no-dynamic-linker", "--build-id=none", "--hash-style=gnu", "-o", exe, obj],
                           check=True, capture_output=True)
            args = ["python3", ROOT/"tests/r82/cfg_oracle.py", "--backend", exe, "--json", folder/(name+".json")]
            if name == "budget_fallback":
                args.append("--expect-local-only")
            else:
                args.extend(["--kind", "conflicting"])
            cp = subprocess.run(args, capture_output=True, timeout=60)
            if name == "budget_fallback":
                assert cp.returncode == 0, (name, cp.stdout, cp.stderr)
                results[name] = "pass: all48 canonical SSA outputs exactly match frozenR81"
            else:
                assert cp.returncode != 0 and b"conflicting fact incorrectly used" in cp.stderr, (name, cp.stdout, cp.stderr)
                results[name] = "pass: unsound conflict-to-zero merge is rejected by native oracle"
            print("PASS", name, results[name], flush=True)
    out = ROOT/"docs/verification/r82/controls.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(results, indent=2)+"\n")


if __name__ == "__main__":
    main()
