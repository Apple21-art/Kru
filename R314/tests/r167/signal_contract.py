#!/usr/bin/env python3
"""Exercise the frozen science160 real FFT convolution ABI."""
import argparse
import ctypes as C
import mmap
from pathlib import Path
import subprocess
import tempfile
import unittest

import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
P = C.POINTER(C.c_double)
Z = C.c_size_t
Q = C.POINTER(Z)
SENTINEL = np.uint64(0x4FE123456789ABCD)


def ptr(a):
    return None if a is None else a.ctypes.data_as(P)


def doubles(n):
    return np.full(n, SENTINEL, dtype=np.uint64).view(np.float64)


def sizes(an, bn):
    counts = [Z() for _ in range(3)]
    status = SIZES(an, bn, *(C.byref(x) for x in counts))
    if status != 0:
        raise AssertionError(f'sizes({an}, {bn}) returned {status}')
    return tuple(x.value for x in counts)


def prep(kernel, an, extra=0):
    pc, wc, ec = sizes(an, len(kernel))
    plan, work = doubles(pc + extra), doubles(wc + extra)
    assert PLAN(ptr(kernel), len(kernel), an, ptr(plan), len(plan), ptr(work), len(work)) == 0
    assert np.all(plan.view(np.uint64)[pc:] == SENTINEL)
    assert np.all(work.view(np.uint64)[wc:] == SENTINEL)
    return plan, ec


def run_plan(a, plan, out, work):
    return EXEC(ptr(a), len(a), ptr(plan), len(plan), ptr(out), len(out), ptr(work), len(work))


class Convolution(unittest.TestCase):
    def assert_unchanged(self, arr):
        self.assertTrue(np.all(arr.view(np.uint64) == SENTINEL))

    def test_reused_plan_and_full_output(self):
        rng = np.random.default_rng(167160)
        for an, bn in [(1, 1), (1, 2), (2, 1), (1, 17), (17, 1), (2, 2), (2, 3),
                       (3, 3), (7, 11), (32, 41), (126, 3), (257, 153), (513, 512),
                       (1536, 97), (5, 2048), (2003, 2001)]:
            with self.subTest(an=an, bn=bn):
                n = 1 << (an + bn - 2).bit_length()
                pc, wc, ec = sizes(an, bn)
                self.assertEqual((pc, wc, ec), (4 + 2*n, 2*n, n))
                b = rng.normal(size=bn)
                old_b = b.copy()
                plan, _ = prep(b, an, extra=3)
                old_plan = plan.view(np.uint64).copy()
                b.fill(np.nan)
                for a in (rng.normal(size=an), rng.uniform(-1, 1, an)*2**20):
                    out, work = doubles(an + bn + 2), doubles(ec + 3)
                    self.assertEqual(run_plan(a, plan, out, work), 0)
                    want = np.convolve(a.astype(np.longdouble), old_b.astype(np.longdouble))
                    got = out[:len(want)]
                    scale = np.max(np.abs(want))
                    self.assertLessEqual(np.max(np.abs(got-want)), 2e-13*scale)
                    np.testing.assert_allclose(got, signal.fftconvolve(a, old_b), atol=2e-13*scale, rtol=0)
                    self.assert_unchanged(out[len(want):])
                    self.assert_unchanged(work[ec:])
                np.testing.assert_array_equal(plan.view(np.uint64), old_plan)

    def test_impulses_and_subnormals(self):
        b = np.array([1., -2., 3.])
        plan, wc = prep(b, 5)
        for a, want in [([1, 0, 0, 0, 0], [1, -2, 3, 0, 0, 0, 0]),
                        ([0, 0, 0, 0, 1], [0, 0, 0, 0, 1, -2, 3]),
                        ([0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0])]:
            out = doubles(7)
            self.assertEqual(run_plan(np.array(a, dtype=float), plan, out, doubles(wc)), 0)
            np.testing.assert_allclose(out, want, atol=4e-15, rtol=0)
        a = np.array([np.nextafter(0., 1.)])
        plan, wc = prep(np.array([1.]), 1)
        out = doubles(1)
        self.assertEqual(run_plan(a, plan, out, doubles(wc)), 0)
        np.testing.assert_array_equal(out, a)

    def test_scaling_and_read_only_overlap(self):
        rng = np.random.default_rng(167162)
        for exponent_a, exponent_b in [(-400, -400), (-450, 450), (450, 450)]:
            with self.subTest(exponent_a=exponent_a, exponent_b=exponent_b):
                a = np.ldexp(rng.uniform(-1, 1, 81), exponent_a)
                b = np.ldexp(rng.uniform(-1, 1, 128), exponent_b)
                plan, wc = prep(b, len(a), extra=len(a))
                plan[-len(a):] = a
                original = plan.view(np.uint64).copy()
                out = doubles(len(a)+len(b)-1)
                self.assertEqual(run_plan(plan[-len(a):], plan, out, doubles(wc)), 0)
                want = np.convolve(a.astype(np.longdouble), b.astype(np.longdouble))
                self.assertLessEqual(np.max(np.abs(out-want)), 2e-13*np.max(np.abs(want)))
                np.testing.assert_array_equal(plan.view(np.uint64), original)

    def test_nonfinite_and_arithmetic_fail_without_commit(self):
        a, b = np.ones(5), np.ones(4)
        pc, wc, ec = sizes(len(a), len(b))
        plan, work = doubles(pc), doubles(wc)
        for value, code in [(np.inf, -4), (np.nan, -4), (np.finfo(float).max, -6)]:
            kernel = np.full(len(b), value)
            self.assertEqual(PLAN(ptr(kernel), len(b), len(a), ptr(plan), pc, ptr(work), wc), code)
            self.assert_unchanged(plan)
        plan, _ = prep(b, len(a))
        out = doubles(len(a)+len(b)-1)
        for value, code in [(np.inf, -4), (np.nan, -4), (np.finfo(float).max, -6)]:
            a.fill(value)
            self.assertEqual(run_plan(a, plan, out, doubles(ec)), code)
            self.assert_unchanged(out)
        a = np.array([1e200])
        plan, ec = prep(a, 1)
        self.assertEqual(run_plan(a, plan, out, doubles(ec)), -6)
        self.assert_unchanged(out)

    def test_plan_detects_corruption_and_wrong_input_length(self):
        a = np.arange(13, dtype=float)
        plan, ec = prep(np.ones(7), len(a))
        out, work = doubles(19), doubles(ec)
        bits = plan.view(np.uint64)
        for word in range(len(bits)):
            for bit in range(64) if word < 4 else (word % 64,):
                with self.subTest(word=word, bit=bit):
                    mask = np.uint64(1 << bit)
                    bits[word] ^= mask
                    self.assertEqual(run_plan(a, plan, out, work), -1)
                    self.assert_unchanged(out)
                    bits[word] ^= mask
        self.assertEqual(run_plan(a[:-1], plan, out, work), -1)
        self.assert_unchanged(out)
        self.assertEqual(run_plan(a, plan, out, work), 0)

    def test_sizing_errors_leave_counts_unchanged(self):
        counts = [Z(123) for _ in range(3)]
        args = [C.byref(x) for x in counts]
        self.assertEqual(SIZES(0, 1, *args), -1)
        self.assertEqual(SIZES(1, 0, *args), -1)
        self.assertEqual(SIZES(1 << 62, 1, *args), -1)
        self.assertEqual(SIZES(1 << 59, 1, *args), -1)
        self.assertEqual(SIZES(2, 2, *args[:2], None), -1)
        self.assertEqual(SIZES(2, 2, args[0], args[0], args[2]), -2)
        self.assertEqual([x.value for x in counts], [123]*3)

    def test_capacities_aliases_and_address_overflow(self):
        a, b = np.ones(5), np.ones(4)
        pc, wc, ec = sizes(len(a), len(b))
        plan, work = doubles(pc), doubles(wc)
        out = doubles(len(a)+len(b)-1)
        self.assertEqual(PLAN(ptr(b), len(b), len(a), ptr(plan), pc-1, ptr(work), wc), -3)
        self.assertEqual(PLAN(ptr(b), len(b), len(a), ptr(plan), pc, ptr(work), wc-1), -3)
        self.assertEqual(PLAN(ptr(plan[-4:]), len(b), len(a), ptr(plan), pc, ptr(work), wc), -2)
        self.assertEqual(PLAN(ptr(b), len(b), len(a), ptr(plan), pc, ptr(plan[-wc:]), wc), -2)
        self.assertEqual(PLAN(None, len(b), len(a), ptr(plan), pc, ptr(work), wc), -1)
        self.assert_unchanged(plan)
        plan, _ = prep(b, len(a))
        self.assertEqual(EXEC(ptr(a), len(a), ptr(plan), pc-1, ptr(out), len(out), ptr(work), ec), -3)
        self.assertEqual(EXEC(ptr(a), len(a), ptr(plan), 3, ptr(out), len(out), ptr(work), ec), -3)
        self.assertEqual(EXEC(ptr(a), len(a), ptr(plan), pc, ptr(out), len(out)-1, ptr(work), ec), -3)
        self.assertEqual(EXEC(ptr(a), len(a), ptr(plan), pc, ptr(out), len(out), ptr(work), ec-1), -3)
        self.assertEqual(EXEC(ptr(out), len(a), ptr(plan), pc, ptr(out), len(out), ptr(work), ec), -2)
        self.assertEqual(EXEC(ptr(a), len(a), ptr(plan), pc, ptr(plan[-len(out):]), len(out), ptr(work), ec), -2)
        near_end = C.cast((1 << 64)-8, P)
        unaligned = C.cast(a.ctypes.data+1, P)
        self.assertEqual(EXEC(near_end, len(a), ptr(plan), pc, ptr(out), len(out), ptr(work), ec), -1)
        self.assertEqual(EXEC(unaligned, len(a), ptr(plan), pc, ptr(out), len(out), ptr(work), ec), -1)
        self.assert_unchanged(out)
        alias = doubles(len(out)+ec+2)
        self.assertEqual(EXEC(ptr(a), len(a), ptr(plan), pc, ptr(alias), len(out)+1,
                              ptr(alias[len(out):]), ec), -2)
        self.assert_unchanged(alias)

    def test_exact_spans_against_guard_pages_and_readonly_plan(self):
        page = mmap.PAGESIZE
        libc = C.CDLL(None, use_errno=True)
        libc.mprotect.argtypes = [C.c_void_p, Z, C.c_int]
        libc.mprotect.restype = C.c_int
        maps = []
        def at_guard(n, high):
            area = mmap.mmap(-1, page*3, prot=mmap.PROT_READ | mmap.PROT_WRITE)
            maps.append(area)
            address = C.addressof(C.c_char.from_buffer(area))
            self.assertEqual(libc.mprotect(address, page, 0), 0)
            self.assertEqual(libc.mprotect(address+2*page, page, 0), 0)
            offset = 2*page-n*8 if high else page
            return np.ndarray((n,), dtype=np.float64, buffer=area, offset=offset), address+page
        for high in (False, True):
            for an, bn in [(1, 1), (2, 1), (19, 32)]:
                pc, wc, ec = sizes(an, bn)
                a, a_page = at_guard(an, high)
                b, b_page = at_guard(bn, high)
                plan, plan_page = at_guard(pc, high)
                work, _ = at_guard(wc, high)
                exec_work, _ = at_guard(ec, high)
                out, _ = at_guard(an+bn-1, high)
                a[:] = np.arange(an)+1
                b[:] = -np.arange(bn)-1
                self.assertEqual(libc.mprotect(a_page, page, mmap.PROT_READ), 0)
                self.assertEqual(libc.mprotect(b_page, page, mmap.PROT_READ), 0)
                self.assertEqual(PLAN(ptr(b), bn, an, ptr(plan), pc, ptr(work), wc), 0)
                self.assertEqual(libc.mprotect(plan_page, page, mmap.PROT_READ), 0)
                self.assertEqual(run_plan(a, plan, out, exec_work), 0)
                np.testing.assert_allclose(out, np.convolve(a, b), atol=1e-10, rtol=0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--object', type=Path, help='ELF object to test, otherwise decode the pinned hex')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='signal-contract-') as td:
        td = Path(td)
        obj = args.object
        if obj is None:
            obj = td/'science160.o'
            obj.write_bytes(bytes.fromhex((ROOT/'runtime/science160/libkru_science160.o.hex').read_text()))
        shared = td/'science160.so'
        subprocess.run(['gcc', '-shared', '-o', str(shared), str(obj)], check=True)
        lib = C.CDLL(str(shared))
        global SIZES, PLAN, EXEC
        try:
            SIZES = lib.kru_sci160_convolve_fft_sizes
            PLAN = lib.kru_sci160_convolve_fft_plan
            EXEC = lib.kru_sci160_convolve_fft
        except AttributeError as missing:
            raise AssertionError('frozen object does not export planned real FFT convolution') from missing
        SIZES.argtypes = [Z, Z, Q, Q, Q]
        PLAN.argtypes = [P, Z, Z, P, Z, P, Z]
        EXEC.argtypes = [P, Z, P, Z, P, Z, P, Z]
        for f in (SIZES, PLAN, EXEC):
            f.restype = C.c_int
        result = unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(Convolution))
        if not result.wasSuccessful():
            raise SystemExit(1)


if __name__ == '__main__':
    main()
