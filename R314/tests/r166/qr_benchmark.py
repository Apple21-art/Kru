#!/usr/bin/env python3
"""Measure exact R165 and candidate objects with the same native LAPACK observer."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import statistics
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
RELATIVE_OBJECT = Path("runtime/science164/libkru_science164.o.hex")
R165_SHA256 = "9a17b737ec3a0fe8de4037b2142fccd253aa18316449dd66a6888bab844da08f"
METHODS = {"r164": "r165", "r165": "r166", "r165_aa": "r166_aa", "lapack": "lapack"}
THREADS = {"OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1", "MKL_NUM_THREADS": "1", "BLIS_NUM_THREADS": "1"}


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True, help="R165 object hex")
    parser.add_argument("--object", type=Path, help="candidate ELF object (default frozen R166)")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--iterations", type=int, default=0)
    parser.add_argument("--samples", type=int, default=9)
    parser.add_argument("--shapes", default="8x4,17x9,32x16,64x32,65x33,128x32,129x65,256x160")
    parser.add_argument("--verify-gain", action="store_true", help="require 15%% geometric mean gain in factor and thin-Q for n >= 32")
    args = parser.parse_args()
    old = bytes.fromhex(args.baseline.read_text())
    if sha256(old) != R165_SHA256:
        parser.error("baseline object is not the released R165 QR object")
    new = args.object.read_bytes() if args.object else bytes.fromhex((ROOT / RELATIVE_OBJECT).read_text())
    source = ROOT / "tests/r165/qr_benchmark.c"
    with tempfile.TemporaryDirectory(prefix="kru-qr166-bench-") as temporary:
        work = Path(temporary)
        previous, candidate, observer = (work / name for name in ("r165.o", "r166.o", "observer"))
        previous.write_bytes(old)
        candidate.write_bytes(new)
        rename = ["objcopy"]
        # The R165 observer uses r164_* for its baseline and public names for
        # both candidate measurements. Keep its native timing loop byte-identical.
        for name in ("factor", "solve", "apply", "thin_q"):
            rename += ["--redefine-sym", f"kru_sci164_qr_{name}=r164_qr_{name}"]
        subprocess.run(rename + [previous], check=True)
        subprocess.run([
            "cc", "-O2", "-std=c11", "-Wall", "-Wextra", "-Werror",
            "-I" + str(ROOT / "include"), source, previous, candidate,
            "-l:liblapack.so.3", "-l:libblas.so.3", "-lm", "-o", observer,
        ], check=True)
        libraries = {}
        for line in subprocess.check_output(["ldd", observer], text=True).splitlines():
            parts = line.split()
            if len(parts) > 2 and parts[1] == "=>" and parts[0] in {"libblas.so.3", "liblapack.so.3"}:
                path = Path(parts[2]).resolve()
                libraries[parts[0]] = {"path": str(path), "sha256": sha256(path.read_bytes())}
        results = []
        for shape in args.shapes.split(","):
            m, n = shape.split("x")
            result = json.loads(subprocess.check_output(
                [observer, m, n, str(args.iterations), str(args.samples)],
                env=os.environ | THREADS, text=True,
            ))
            for row in result["results"]:
                row["median_ns"] = {METHODS[key]: value for key, value in row["median_ns"].items()}
                row["samples_ns_sorted"] = {METHODS[key]: value for key, value in row["samples_ns_sorted"].items()}
                row["r165_over_r166"] = row.pop("r164_over_r165")
                row["r166_over_lapack"] = row.pop("r165_over_lapack")
            results.append(result)
    improvements = {}
    for operation in ("factor", "thin_q"):
        ratios = [
            row["r165_over_r166"]
            for result in results if result["n"] >= 32
            for row in result["results"] if row["operation"] == operation
        ]
        if ratios:
            improvements[operation] = statistics.geometric_mean(ratios)
    gain_failed = args.verify_gain and (len(improvements) != 2 or min(improvements.values()) < 1.15)
    report = {
        "status": "FAIL" if gain_failed else "PASS",
        "mode": "timing" if args.iterations else "verification_only",
        "cpu": next(row.split(":", 1)[1].strip() for row in Path("/proc/cpuinfo").read_text().splitlines() if row.startswith("model name")),
        "affinity": sorted(os.sched_getaffinity(0)),
        "objects": {key: {"bytes": len(raw), "sha256": sha256(raw)} for key, raw in (("r165", old), ("r166", new))},
        "observer_source_sha256": sha256(source.read_bytes()),
        "compiler": subprocess.check_output(["cc", "--version"], text=True).splitlines()[0],
        "libraries": libraries,
        "threads": THREADS,
        "method": "Four-way rotating native R165/R166/R166 A-A/reference LAPACK batches. Both Kru sides include checks and atomic commit. LAPACK includes destructive-input copies. Layout packing occurs before timing. One host and descriptive medians.",
        "factor_thin_q_geomean_r165_over_r166_n32_and_up": improvements,
        "results": results,
    }
    result = json.dumps(report, indent=2) + "\n"
    if args.output:
        args.output.write_text(result)
    else:
        print(result, end="")
    if gain_failed:
        raise SystemExit(f"QR gain below 1.15x for n >= 32: {improvements}")


if __name__ == "__main__":
    main()
