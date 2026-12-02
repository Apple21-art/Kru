"""A genuine arithmetic-path regression: one setup divide per recursive call.

The instrumented instruction is the real wide_div in an otherwise unchanged
strict development build. It observes hardware division rather than source text.
Every counted operation must also match Python's exact quotient and remainder.
"""
import ctypes as C
from pathlib import Path
import random
import tempfile
import unittest
from bigint_support import U, P, array, number, count, load_probe


class ReciprocalReuse(unittest.TestCase):
    def test_recursive_public_division_reuses_one_reciprocal(self):
        g = random.Random(160)
        an, bn = 1029, 513  # smooth width 544, recursive leaf width 17
        a = g.getrandbits(64 * an) | (1 << (64 * an - 1))
        b = g.getrandbits(64 * bn) | (1 << (64 * bn - 1)) | 1
        with tempfile.TemporaryDirectory() as td:
            lib = load_probe(Path(td))
            cap = lib.kru_big53_fast_div_scratch_limbs(an, bn)
            aa, bb = array(a, an), array(b, bn)
            q, r = (U * (an - bn + 1))(), (U * bn)()
            w = (U * (cap + 2))()
            w[0] = w[-1] = 0x160
            before = bytes(aa), bytes(bb)
            calls = count(lib)
            calls[0] = 0
            rc = lib.kru_big53_udivrem_compact(aa, an, bb, bn, q, len(q), r, bn,
                                               C.cast(C.byref(w, 8), P), cap)
            self.assertEqual(rc, 0)
            self.assertEqual((number(q), number(r)), divmod(a, b))
            self.assertEqual((bytes(aa), bytes(bb)), before)
            self.assertEqual((w[0], w[-1]), (0x160, 0x160))
            self.assertEqual(calls[0], 1, 'recursive leaves must share one reciprocal setup')

    def test_private_seventeen_limb_leaf_uses_shared_estimate(self):
        n = 17
        radix = 1 << (64 * n)
        g = random.Random(16017)
        b = g.randrange(radix // 2, radix)
        a = b * g.randrange(radix // 2, radix - 1) + b - 1
        with tempfile.TemporaryDirectory() as td:
            lib = load_probe(Path(td))
            aa, bb = array(a, 2 * n), array(b, n)
            q, r, w = (U * n)(), (U * n)(), (U * (2 * n + 1))()
            calls = count(lib)
            calls[0] = 0
            self.assertEqual(lib.probe2(aa, bb, n, q, r, w, len(w)), 0)
            self.assertEqual((number(q), number(r)), divmod(a, b))
            self.assertEqual(calls[0], 1, 'a leaf root amortizes setup over all seventeen digits')

    def test_public_schoolbook_crossover_remains_thirty_two_digits(self):
        g = random.Random(16032)
        bn = 7
        with tempfile.TemporaryDirectory() as td:
            lib = load_probe(Path(td))
            for qn, expected in [(31, 31), (32, 1)]:
                an = bn + qn - 1
                a = g.getrandbits(64 * an) | (1 << (64 * an - 1))
                b = g.getrandbits(64 * bn) | (1 << (64 * bn - 1)) | 1
                aa, bb = array(a, an), array(b, bn)
                q, r, w = (U * qn)(), (U * bn)(), (U * (an + bn + 1))()
                count(lib)[0] = 0
                self.assertEqual(lib.kru_big53_udivrem_compact(aa, an, bb, bn, q, qn, r, bn, w, len(w)), 0)
                self.assertEqual((number(q), number(r)), divmod(a, b))
                self.assertEqual(count(lib)[0], expected)

    def test_all_observed_leaf_denominators_keep_normalized_top_word(self):
        g = random.Random(16004)
        with tempfile.TemporaryDirectory() as td:
            lib = load_probe(Path(td), native=True)
            for an, bn in [(192, 128), (194, 129), (770, 513), (1873, 811),
                           (3499, 1477), (8195, 3079)]:
                for shift in [0, 1, 31, 63]:
                    a = g.getrandbits(64 * an) | (1 << (64 * an - 1))
                    b = (g.getrandbits(64 * bn) >> shift) | (1 << (64 * bn - shift - 1)) | 1
                    top = ((b << shift) >> (64 * (bn - 1))) & ((1 << 64) - 1)
                    aa, bb = array(a, an), array(b, bn)
                    cap = lib.kru_big53_fast_div_scratch_limbs(an, bn)
                    q, r, w = (U * (an - bn + 1))(), (U * bn)(), (U * cap)()
                    counters = count(lib)
                    counters[0], counters[1], counters[2], counters[3] = 0, 0, top, 0
                    self.assertEqual(lib.kru_big53_udivrem_compact(aa, an, bb, bn, q, len(q), r, bn, w, cap), 0)
                    self.assertEqual((number(q), number(r)), divmod(a, b))
                    self.assertGreater(counters[1], 0)
                    self.assertEqual(counters[3], 0, 'every real leaf must preserve the original normalized endpoint')
                    self.assertEqual(counters[0], 1)

    def test_native_recursive_and_saturated_estimates_are_exact(self):
        g = random.Random(16003)
        with tempfile.TemporaryDirectory() as td:
            lib = load_probe(Path(td), native=True)
            for n in [1, 17, 31, 32, 34, 64, 68, 128, 136, 272, 544]:
                radix = 1 << (64 * n)
                for hi in [radix // 2, g.randrange(radix // 2, radix), radix - 1]:
                    for lo in [1, radix // 2, radix - 1]:
                        b = hi * radix + lo
                        for mid in [0, lo - 1]:
                            a = hi * radix * radix + mid * radix + g.getrandbits(64 * n)
                            aa, bb = array(a, 3 * n), array(b, 2 * n)
                            q, r = (U * n)(), (U * (2 * n))()
                            w = (U * (128 * n + 2))()
                            w[0] = w[-1] = 0x160
                            before = bytes(aa), bytes(bb)
                            counters = count(lib)
                            counters[0], counters[1], counters[2], counters[3] = 0, 0, hi >> (64 * (n - 1)), 0
                            self.assertEqual(lib.probe3(aa, bb, n, q, r, C.cast(C.byref(w, 8), P), len(w) - 2), 0)
                            self.assertEqual((number(q), number(r)), divmod(a, b))
                            self.assertEqual((bytes(aa), bytes(bb)), before)
                            self.assertEqual((w[0], w[-1]), (0x160, 0x160))
                            self.assertEqual(counters[3], 0)
                            self.assertEqual(counters[0], 1)


if __name__ == '__main__':
    unittest.main()
