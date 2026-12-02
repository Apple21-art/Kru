#!/usr/bin/env python3
"""Exercise direct thin-Q columns and the finite-scan lanes against R165."""

import argparse
import ctypes as C
import json
from pathlib import Path
import subprocess
import tempfile

from qr_benchmark import RELATIVE_OBJECT, ROOT, R165_SHA256, sha256

DOUBLE = C.c_double
POINTER = C.POINTER(DOUBLE)
SIZE = C.c_size_t
SENTINEL = 17.25
SIGNALING_NAN = 0x7FF0000000000001


def library(path, raw):
    obj, shared = path.with_suffix(".o"), path.with_suffix(".so")
    obj.write_bytes(raw)
    subprocess.run(["ld", "-shared", "-z", "noexecstack", "-o", shared, obj], check=True)
    lib = C.CDLL(str(shared))
    lib.kru_sci164_qr_thin_q.argtypes = [POINTER, POINTER, SIZE, SIZE, POINTER, SIZE, POINTER, SIZE]
    lib.kru_sci164_qr_factor.argtypes = [POINTER, SIZE, SIZE, POINTER, SIZE, POINTER, SIZE, POINTER, SIZE]
    return lib


def doubles(values):
    return (DOUBLE * len(values))(*values)


def compact_result(lib, matrix, tau, m, n, status):
    matrix = doubles([*matrix, float("nan")])
    tau = doubles([*tau, float("nan")])
    before = (bytes(matrix), bytes(tau))
    out, work = (doubles([SENTINEL] * (m * n + 2)) for _ in range(2))
    rc = lib.kru_sci164_qr_thin_q(matrix, tau, m, n, out, len(out), work, len(work))
    assert rc == status, (m, n, status, rc)
    assert (bytes(matrix), bytes(tau)) == before
    assert out[-2:] == work[-2:] == [SENTINEL, SENTINEL]
    if rc:
        assert out[:] == [SENTINEL] * len(out)
    return bytes(out)


def check_compact(baseline, candidate):
    cases = 0
    tiny = float.fromhex("0x0.0000000000001p-1022")
    largest = float.fromhex("0x1.fffffffffffffp1023")
    for m, n in ((2, 1), (8, 4), (9, 8), (17, 13), (19, 17), (17, 17)):
        values = [-0.0, 0.0, -tiny, tiny, -0.75, 0.25, -1.25, 0.625]
        matrix = [values[(i * 3 + j * 5) % len(values)] for i in range(m) for j in range(n)]
        cases_for_shape = [
            (matrix, [values[(3 * i + 4) % len(values)] for i in range(n)], 0),
            (matrix, [1.0] * n, 0),
            (matrix, [-0.0] * n, 0),
            (matrix, [tiny] * n, 0),
            ([largest] * (m * n), [2.0] * n, -6),
            ([largest] * (m * n), [0.0] * n, 0),
        ]
        for compact, tau, status in cases_for_shape:
            assert compact_result(baseline, compact, tau, m, n, status) == compact_result(
                candidate, compact, tau, m, n, status
            ), (m, n, tau)
            cases += 1
    return cases


def check_scan(candidate):
    cases = 0
    for m, n in ((17, 9), (17, 10)):
        count = m * n
        for index in (*range(16), *range(count - 9, count)):
            matrix = doubles([0.125] * count)
            C.cast(matrix, C.POINTER(C.c_uint64))[index] = SIGNALING_NAN
            qr = doubles([SENTINEL] * count)
            tau = doubles([SENTINEL] * n)
            work = doubles([SENTINEL] * (count + n))
            assert candidate.kru_sci164_qr_factor(matrix, m, n, qr, count, tau, n, work, count + n) == -4, (m, n, index)
            assert qr[:] == [SENTINEL] * count and tau[:] == [SENTINEL] * n
            cases += 1
    return cases


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True, help="R165 object hex")
    parser.add_argument("--object", type=Path, help="candidate ELF object (default frozen R166)")
    args = parser.parse_args()
    old = bytes.fromhex(args.baseline.read_text())
    if sha256(old) != R165_SHA256:
        parser.error("baseline object is not the released R165 QR object")
    new = args.object.read_bytes() if args.object else bytes.fromhex((ROOT / RELATIVE_OBJECT).read_text())
    with tempfile.TemporaryDirectory(prefix="kru-qr166-compact-") as directory:
        d = Path(directory)
        baseline, candidate = library(d / "old", old), library(d / "new", new)
        print(json.dumps({
            "status": "PASS",
            "baseline_object_sha256": sha256(old),
            "candidate_object_sha256": sha256(new),
            "supplied_compact_factor_exact_cases": check_compact(baseline, candidate),
            "signaling_nan_scan_and_atomicity_cases": check_scan(candidate),
        }, indent=2))


if __name__ == "__main__":
    main()
