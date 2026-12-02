#!/usr/bin/env python3
"""Check batched QR against the released scalar ABI and exercise buffer errors."""

import argparse
import ctypes as C
import hashlib
import json
import mmap
from pathlib import Path
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
OBJECT = Path("runtime/science164/libkru_science164.o.hex")
R166_SHA256 = "ccc38cb61ab5f5c53a7c912beb252f42859467b29c8dd5341c3d27db1e273545"
D = C.c_double
P = C.POINTER(D)
Z = C.c_size_t
I = C.c_int
SENTINEL = 31.25
WIDTHS = (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 16, 17, 25)
SHAPES = ((1, 1), (3, 1), (3, 3), (8, 4), (17, 9), (24, 17), (32, 16), (65, 33))


def sha(data):
    return hashlib.sha256(data).hexdigest()


def doubles(values):
    return (D * len(values))(*values)


def poison(array, index):
    C.cast(array, C.POINTER(C.c_uint64))[index] = 0x7FF0000000000001


def load(directory, name, raw, many=False):
    obj, shared = (directory / (name + suffix) for suffix in (".o", ".so"))
    obj.write_bytes(raw)
    link = ["ld", "-shared", "-z", "noexecstack", "-o", shared, obj]
    if many:
        abi = directory / "abi.o"
        subprocess.run(["as", "--64", "-o", abi, ROOT / "tests/r167/qr_many_abi.S"], check=True)
        link.append(abi)
    subprocess.run(link, check=True)
    lib = C.CDLL(str(shared))
    signatures = {"factor": [P, Z, Z, P, Z, P, Z, P, Z],
                  "solve": [P, P, Z, Z, P, P, Z, P, Z],
                  "apply": [P, P, Z, Z, P, I, P, Z, P, Z]}
    if many:
        signatures.update({"apply_many": [P, P, Z, Z, P, Z, I, P, Z, P, Z],
                           "solve_many": [P, P, Z, Z, P, Z, P, Z, P, Z]})
    functions = {}
    for name, sig in signatures.items():
        fun = getattr(lib, "kru_sci164_qr_" + name)
        fun.argtypes = sig
        fun.restype = I
        functions[name] = fun
    if many:
        lib.qr_many_abi_call.argtypes = [C.c_void_p, C.POINTER(C.c_uint64), C.c_uint32, C.POINTER(I)]
        lib.qr_many_abi_call.restype = I
        functions["abi"] = lib.qr_many_abi_call
    return functions


def factor(lib, m, n, values):
    a = doubles(values)
    qr, tau, w = (doubles([0.] * count) for count in (m * n, n, m * n + n))
    assert lib["factor"](a, m, n, qr, len(qr), tau, len(tau), w, len(w)) == 0
    return qr, tau


def args_for(op, qr, tau, m, n, b, p, out, w):
    return [qr, tau, m, n, b, p] + ([] if op == "solve" else [int(op == "qt")]) + [out, len(out), w, len(w)]


def fun_for(lib, op):
    return lib["solve_many" if op == "solve" else "apply_many"]


def differential(baseline, candidate):
    rng = random.Random(0x167)
    smallest = float.fromhex("0x0.0000000000001p-1022")
    special = [-0.0, 0.0, smallest, -smallest, 2**-1022, -(2**-1022), 0.25, -0.25, 1.0, -1.0]
    checked = 0
    for m, n in SHAPES:
        a = [rng.uniform(-0.75, 0.75) + 3.0 * (i == j) for i in range(m) for j in range(n)]
        ordinary = factor(baseline, m, n, a)
        synthetic = (doubles([2.0 if i == j else rng.choice(special) for i in range(m) for j in range(n)]),
                     doubles([rng.choice(special) for _ in range(n)]))
        for qr, tau in (ordinary, synthetic):
            qr = doubles([*qr, 0.0])
            tau = doubles([*tau, 0.0])
            poison(qr, m * n)
            poison(tau, n)
            for p in WIDTHS:
                values = [rng.choice(special) if i % 3 else rng.uniform(-1., 1.) for i in range(m * p)]
                b = doubles([*values, 0.0])
                poison(b, m * p)
                before = tuple(map(bytes, (qr, tau, b)))
                for op in ("q", "qt", "solve"):
                    rows = n if op == "solve" else m
                    out, w = (doubles([SENTINEL] * (count + 3)) for count in (rows * p, m * p))
                    expected = doubles([SENTINEL] * len(out))
                    for col in range(p):
                        scalar_b, scalar_x, scalar_w = (doubles(v) for v in
                            (values[col::p], [0.] * rows, [0.] * m))
                        trans = [] if op == "solve" else [int(op == "qt")]
                        status = baseline["solve" if op == "solve" else "apply"](
                            qr, tau, m, n, scalar_b, *trans, scalar_x, rows, scalar_w, m)
                        assert status == 0, (op, m, n, p, col, status)
                        expected[col:rows * p:p] = scalar_x[:]
                    status = fun_for(candidate, op)(*args_for(op, qr, tau, m, n, b, p, out, w))
                    assert status == 0 and bytes(out) == bytes(expected), (op, m, n, p, status)
                    assert w[-3:] == [SENTINEL] * 3
                    assert tuple(map(bytes, (qr, tau, b))) == before
                    checked += 1
    return checked


def contract(candidate):
    m, n, p = 5, 3, 9
    qr, tau = factor(candidate, m, n, [0.125 + 2.0 * (i == j) for i in range(m) for j in range(n)])
    b = doubles([0.25] * (m * p))
    maximum = (1 << (8 * C.sizeof(Z))) - 1
    over_span = maximum // 8 + 1
    calls = tails = overlaps = abi_checks = 0
    for op in ("q", "qt", "solve"):
        solve = op == "solve"
        fun = fun_for(candidate, op)
        size_out = (n if solve else m) * p
        out, w = (doubles([SENTINEL] * count) for count in (size_out + 2, m * p + 2))
        args = args_for(op, qr, tau, m, n, b, p, out, w)
        oi, wi = len(args) - 4, len(args) - 2
        ptrs = (0, 1, 4, oi, wi)

        def observe_abi(argv, status, mxcsr):
            slots = (C.c_uint64 * 11)()
            for i, arg in enumerate(argv):
                slots[i] = arg if isinstance(arg, int) else C.cast(arg, C.c_void_p).value or 0
            returned = I(123)
            assert candidate["abi"](fun, slots, mxcsr, C.byref(returned)) == 0
            assert returned.value == status, (op, status, returned.value, mxcsr)

        def error(changes, status, extra=()):
            nonlocal calls, abi_checks
            call = args.copy()
            for index, value in changes.items():
                call[index] = value
            arrays = (qr, tau, b, out, *extra)
            before = tuple(map(bytes, arrays))
            assert fun(*call) == status, (op, changes, status)
            assert tuple(map(bytes, arrays)) == before, (op, status, "atomicity")
            observe_abi(call, status, 0x1F80 | (calls % 64))
            assert tuple(map(bytes, arrays)) == before, (op, status, "ABI atomicity")
            calls += 1
            abi_checks += 1

        for changes in ({2: 0}, {3: 0}, {2: 2}, {2: maximum, 3: 2}, {5: 0},
                        {5: maximum}, {5: over_span // m + 1}, {5: maximum // m + 1}):
            error(changes, -1)
        if not solve:
            for trans in (-1, 2, 0x7fffffff):
                error({6: trans}, -1)
        for ci, needed in ((oi + 1, size_out), (wi + 1, m * p)):
            error({ci: needed - 1}, -3)
            error({ci: over_span}, -1)
        for pi in ptrs:
            for address in (0, 1, maximum - 7):
                error({pi: C.cast(C.c_void_p(address), P)}, -1)
        for pi, needed in ((oi, size_out), (wi, m * p)):
            for peer in ptrs:
                if pi == peer:
                    continue
                error({pi: args[peer]}, -2)
                backing = doubles([SENTINEL] * 256)
                at_end = C.cast(C.byref(backing, 8 * (needed + 1)), P)
                error({pi: backing, peer: at_end}, -2, (backing,))
        for pi, count in ((0, m * n), (1, n), (4, m * p)):
            invalid = doubles([0.25] * count)
            poison(invalid, count - 1)
            error({pi: invalid}, -4, (invalid,))
        huge = float.fromhex("0x1.fffffffffffffp1023")
        rhs = doubles([0.25] * (m * p))
        rhs[-1] = huge
        overflow_qr = doubles([1.0] * (m * n))
        overflow_tau = doubles([2.0] * n)
        error({0: overflow_qr, 1: overflow_tau, 4: rhs}, -6)
        if solve:
            singular = doubles(list(qr))
            singular[(n - 1) * (n + 1)] = -0.0
            error({0: singular}, -5)
            tiny_r = doubles([2.0**-1022 if i == j else 0.0 for i in range(m) for j in range(n)])
            quotient_rhs = doubles(list(b))
            quotient_rhs[n * p - 1] = huge
            error({0: tiny_r, 1: doubles([0.0] * n), 4: quotient_rhs}, -6)

        for flags in range(64):
            observe_abi(args, 0, 0x1F80 | flags)
            abi_checks += 1
        for bad_env in (0x3F80, 0x5F80, 0x7F80, 0x9F80, 0x1FC0, 0x1F00):
            before = bytes(out)
            observe_abi(args, -1, bad_env)
            assert bytes(out) == before
            abi_checks += 1
        assert out[-2:] == w[-2:] == [SENTINEL] * 2
        tails += 2
        backing = doubles([0.125] * (m * p))
        alias = args.copy()
        alias[0] = alias[1] = alias[4] = backing
        assert fun(*alias) == 0 and backing[:] == [0.125] * len(backing)
        overlaps += 1
    return {"errors_and_output_atomicity": calls, "capacity_tails": tails,
            "permitted_input_overlaps": overlaps, "callee_saved_and_mxcsr": abi_checks}


def guard_pages(candidate):
    libc = C.CDLL(None)
    libc.mprotect.argtypes = [C.c_void_p, Z, I]
    page = mmap.PAGESIZE
    m, n = 9, 5
    qr, tau = factor(candidate, m, n, [0.125 + 2.0 * (i == j) for i in range(m) for j in range(n)])
    checked = 0
    for at_end in (False, True):
        for p in WIDTHS:
            for op in ("q", "qt", "solve"):
                regions = []

                def guarded(values):
                    region = mmap.mmap(-1, page * 3, prot=mmap.PROT_READ | mmap.PROT_WRITE)
                    regions.append(region)
                    start = C.addressof(C.c_char.from_buffer(region))
                    assert libc.mprotect(start, page, 0) == 0
                    assert libc.mprotect(start + page * 2, page, 0) == 0
                    count = len(values)
                    array = (D * count).from_address(start + (2 * page - 8 * count if at_end else page))
                    array[:] = values
                    return array

                try:
                    rows = n if op == "solve" else m
                    factors, taus = guarded(qr[:]), guarded(tau[:])
                    b = guarded([0.25] * (m * p))
                    out, w = guarded([SENTINEL] * (rows * p)), guarded([SENTINEL] * (m * p))
                    assert fun_for(candidate, op)(*args_for(op, factors, taus, m, n, b, p, out, w)) == 0
                    checked += 1
                finally:
                    for region in regions:
                        region.close()
    return checked


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--object", type=Path)
    args = parser.parse_args()
    old = bytes.fromhex(args.baseline.read_text())
    if sha(old) != R166_SHA256:
        parser.error("baseline must be the released R166 object")
    new = args.object.read_bytes() if args.object else bytes.fromhex((ROOT / OBJECT).read_text())
    with tempfile.TemporaryDirectory(prefix="kru-qr-many-") as temporary:
        path = Path(temporary)
        previous = load(path, "r166", old)
        current = load(path, "r167", new, many=True)
        report = {"status": "PASS", "baseline_sha256": sha(old), "candidate_sha256": sha(new),
                  "bit_exact_rhs_panels": differential(previous, current), **contract(current),
                  "guard_page_operations": guard_pages(current)}
        print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
