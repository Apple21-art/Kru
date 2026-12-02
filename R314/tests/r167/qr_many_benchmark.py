#!/usr/bin/env python3
"""Measure batched QR with released R166 and native reference LAPACK."""

import argparse
import json
import os
from pathlib import Path
import statistics
import subprocess
import tempfile

from qr_many import OBJECT, R166_SHA256, ROOT, sha

THREADS = {"OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1", "MKL_NUM_THREADS": "1", "BLIS_NUM_THREADS": "1"}
SHAPES = ("8x4x1,8x4x4,17x9x3,17x9x8,32x16x4,32x16x8,32x16x16,64x32x1,64x32x8,"
          "64x32x16,65x33x8,65x33x17,128x32x8,128x32x16,128x32x64,129x65x16,"
          "256x160x8,256x160x16,256x160x32")
OPERATIONS = ("apply_q", "apply_qt", "solve")


def library_identity(observer):
    libraries = {}
    for line in subprocess.check_output(["ldd", observer], text=True).splitlines():
        parts = line.split()
        if len(parts) > 2 and parts[1] == "=>" and parts[0] in {"libblas.so.3", "liblapack.so.3"}:
            path = Path(parts[2]).resolve()
            libraries[parts[0]] = {"path": str(path), "sha256": sha(path.read_bytes())}
    return libraries


def scipy_openblas_identity(path):
    script = """
import ctypes as C
import json
import sys
lib = C.CDLL(sys.argv[1])
config = lib.scipy_openblas_get_config
core = lib.scipy_openblas_get_corename
config.restype = core.restype = C.c_char_p
print(json.dumps({"config": config().decode(), "core": core().decode()}))
"""
    identity = json.loads(subprocess.check_output(
        ["python3", "-c", script, path], env=os.environ | THREADS, text=True))
    if "USE64BITINT" in identity["config"]:
        raise ValueError("the OpenBLAS observer requires an LP64 build")
    return {"path": str(path), "sha256": sha(path.read_bytes()), **identity}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--object", type=Path)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--scipy-openblas", type=Path, help="substitute an LP64 SciPy OpenBLAS shared library")
    parser.add_argument("--shapes", default=SHAPES)
    parser.add_argument("--iterations", type=int, default=0)
    parser.add_argument("--samples", type=int, default=9)
    parser.add_argument("--verify-gain", action="store_true",
                        help="require at least 1.35x geometric-mean speedup on each operation for nrhs >= 4")
    args = parser.parse_args()
    old = bytes.fromhex(args.baseline.read_text())
    if sha(old) != R166_SHA256:
        parser.error("baseline must be the released R166 object")
    new = args.object.read_bytes() if args.object else bytes.fromhex((ROOT / OBJECT).read_text())
    source = ROOT / "tests/r167/qr_many_benchmark.c"
    with tempfile.TemporaryDirectory(prefix="kru-qr-many-bench-") as temporary:
        directory = Path(temporary)
        previous, candidate, observer = (directory / name for name in ("r166.o", "r167.o", "observer"))
        previous.write_bytes(old)
        candidate.write_bytes(new)
        rename = ["objcopy"]
        for name in ("factor", "solve", "apply", "thin_q"):
            rename += ["--redefine-sym", f"kru_sci164_qr_{name}=r166_qr_{name}"]
        subprocess.run(rename + [previous], check=True)
        lapack = ["-l:liblapack.so.3", "-l:libblas.so.3"]
        if args.scipy_openblas:
            library = args.scipy_openblas.resolve()
            lapack = ["-Ddormqr_=scipy_dormqr_", "-Ddtrtrs_=scipy_dtrtrs_", library,
                      f"-Wl,-rpath,{library.parent}"]
        subprocess.run(["cc", "-O2", "-std=c11", "-Wall", "-Wextra", "-Werror", "-I" + str(ROOT / "include"),
                        source, previous, candidate, *lapack, "-lm", "-o", observer],
                       check=True)
        libraries = ({"scipy_openblas": scipy_openblas_identity(library)} if args.scipy_openblas
                     else library_identity(observer))
        results = [json.loads(subprocess.check_output(
            [observer, *shape.split("x"), str(args.iterations), str(args.samples)],
            env=os.environ | THREADS, text=True)) for shape in args.shapes.split(",")]
    for result in results:
        for row in result["results"]:
            ns = row["median_ns"]
            row["r166_over_r167"] = ns["r166_repeated"] / ns["r167_panel"]
            row["r167_over_lapack"] = ns["r167_panel"] / ns["lapack"]
            row["r167_aa_over_r167"] = ns["r167_aa"] / ns["r167_panel"]
    gains = {}
    for operation in OPERATIONS:
        ratios = [row["r166_over_r167"] for result in results if result["nrhs"] >= 4
                  for row in result["results"] if row["operation"] == operation]
        if ratios:
            gains[operation] = statistics.geometric_mean(ratios)
    failed = args.verify_gain and (len(gains) != len(OPERATIONS) or min(gains.values()) < 1.35)
    report = {
        "status": "FAIL" if failed else "PASS",
        "mode": "timing" if args.iterations else "verification_only",
        "cpu": next(row.split(":", 1)[1].strip() for row in Path("/proc/cpuinfo").read_text().splitlines() if row.startswith("model name")),
        "affinity": sorted(os.sched_getaffinity(0)),
        "objects": {key: {"bytes": len(raw), "sha256": sha(raw)} for key, raw in (("r166", old), ("r167", new))},
        "observer_source_sha256": sha(source.read_bytes()),
        "compiler": subprocess.check_output(["cc", "--version"], text=True).splitlines()[0],
        "libraries": libraries,
        "threads": THREADS,
        "method": "Four-way rotating native R166 repeated/R167 panel/R167 A-A/LAPACK batches. Shared Kru compact factors and fixed input; prepacked native layouts. Both Kru methods include validation and atomic output; LAPACK includes destructive RHS copy. Factorization outside timing.",
        "geomean_r166_over_r167_nrhs4_and_up": gains,
        "results": results,
    }
    output = json.dumps(report, indent=2) + "\n"
    if args.output:
        args.output.write_text(output)
    else:
        print(output, end="")
    if failed:
        raise SystemExit(f"QR panel gain below 1.35x for nrhs >= 4: {gains}")


if __name__ == "__main__":
    main()
