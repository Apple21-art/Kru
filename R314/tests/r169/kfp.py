"""Exact rational oracle for the actual native KFP object."""
import argparse
import bisect
import ctypes as C
from fractions import Fraction as Q
import json
import math
from pathlib import Path
import random
import struct
import subprocess as S
import tempfile

ROOT = Path(__file__).resolve().parents[2]
U8, U32, U64 = C.c_uint8, C.c_uint32, C.c_uint64
P8, P32, P64 = C.POINTER(U8), C.POINTER(U32), C.POINTER(U64)
Z = C.c_size_t
SIGN32 = 1 << 31


class View(C.Structure):
    _fields_ = [("values", P8), ("value_bytes", Z), ("scales", P8),
                ("scale_bytes", Z), ("count", Z), ("format", C.c_uint)]


def pow2(n):
    return Q(2)**n


def decode(k, fmt):
    mantissa = (3, 2)[fmt]
    bias = (7, 15)[fmt]
    e = (k & 127) >> mantissa
    f = k & ((1 << mantissa) - 1)
    value = (f | ((1 << mantissa) if e else 0)) * pow2(max(e, 1) - bias - mantissa)
    return -value if k & 128 else value


TABLES = [[decode(i, f) for i in range(top + 1)] for f, top in enumerate((126, 123))]


def nearest(value, fmt):
    table = TABLES[fmt]
    i = bisect.bisect_left(table, value)
    if i == 0 or i == len(table) or table[i] == value:
        return min(i, len(table) - 1)
    low, high = value - table[i - 1], table[i] - value
    return i - 1 if low < high or (low == high and i & 1) else i


def bits32(x):
    try:
        return struct.unpack("<I", struct.pack("<f", x))[0]
    except OverflowError:
        return 0xff800000 if x < 0 else 0x7f800000


def bits64(x):
    return struct.unpack("<Q", struct.pack("<d", x))[0]


def value32(bits):
    return struct.unpack("<f", struct.pack("<I", bits))[0]


def span(values, scales, fmt, length=None):
    a, b = (U8 * len(values))(*values), (U8 * len(scales))(*scales)
    return View(a, len(a), b, len(b), len(a) if length is None else length, fmt)


def bind(lib):
    signatures = {
        "scale_bytes": ([Z], Z),
        "quantize": ([P32, Z, P8, Z, P8, Z, C.c_uint], C.c_int),
        "dequantize": ([C.POINTER(View), P32, Z], C.c_int),
        "dot": ([C.POINTER(View), C.POINTER(View), P64], C.c_int),
    }
    for name, (args, result) in signatures.items():
        f = getattr(lib, "kru_kfp_" + name)
        f.argtypes, f.restype = args, result


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--object", type=Path)
    p.add_argument("--root", type=Path, default=ROOT)
    args = p.parse_args()
    checks = dict(quantized_elements=0, decoded_elements=0, exact_dots=0, error_cases=0)
    rng = random.Random(1690169)
    with tempfile.TemporaryDirectory(prefix="kru-kfp-") as tmp:
        tmp = Path(tmp)
        obj = args.object.resolve() if args.object else tmp / "kfp169.o"
        if not args.object:
            S.run([args.root / "kru", "runtime", "object", "kfp169", obj], check=True)
        so = tmp / "kfp.so"
        S.run(["ld", "-shared", "-z", "noexecstack", "-o", so, obj], check=True)
        lib = C.CDLL(str(so))
        bind(lib)
        quant, dequant, dot = lib.kru_kfp_quantize, lib.kru_kfp_dequantize, lib.kru_kfp_dot
        for f, table in enumerate(TABLES):
            ties = [bits32((a + b) / 2) for a, b in zip(table, table[1:])]
            for n in (0, 1, 15, 31, 32, 33, 65, 127, 513, 1027):
                assert lib.kru_kfp_scale_bytes(n) == (n + 31) // 32
                u = [rng.randrange(0x7f800000) | (rng.randrange(2) << 31) for _ in range(n)]
                u[:min(7, n)] = [0, SIGN32, 1, SIGN32 | 1, 0x007fffff, 0x00800000, 0x7f7fffff][:n]
                for u in (u, [bits32(float(table[-1]))] * n, [SIGN32] * n,
                          ([bits32(table[-1])] + ties + [x | SIGN32 for x in ties])[:n]):
                    src = (U32 * len(u))(*u)
                    count = len(src)
                    ns = (count + 31) // 32
                    values, scales = (U8 * (count + 1))(), (U8 * (ns + 1))()
                    values[count] = scales[ns] = 170
                    assert quant(src, count, values, len(values), scales, len(scales), f) == 0
                    for block, pos in enumerate(range(0, count, 32)):
                        exact = [Q(value32(k)) for k in u[pos:pos + 32]]
                        peak = max(map(abs, exact))
                        e = 0
                        if peak:
                            e = next(e for e in range(-127, 128) if peak <= table[-1] * pow2(e))
                        assert scales[block] == e + 127, (f, peak, scales[block], e)
                        for j, x in enumerate(exact):
                            raw = u[pos + j]
                            want = nearest(abs(x) / pow2(e), f) | ((raw >> 24) & 128)
                            assert values[pos + j] == want, (f, pos + j, raw, values[pos + j], want)
                    assert values[count] == scales[ns] == 170
                    packed = View(values, count, scales, ns, count, f)
                    out = (U32 * (count + 1))()
                    out[count] = 0x55555555
                    assert dequant(C.byref(packed), out, len(out)) == 0
                    for i in range(count):
                        code, scale = values[i], scales[i // 32]
                        want = bits32(float(decode(code, f) * pow2(scale - 127)))
                        if code == 128:
                            want |= SIGN32
                        assert out[i] == want, (f, code, scale, out[i], want)
                    assert out[count] == 0x55555555
                    checks["quantized_elements"] += count
                    checks["decoded_elements"] += count
            # Exercise every scale byte with selected values at each format boundary.
            for e in range(255):
                codes = [0, 128, 1, 129, 7, 12, len(table)-1, (len(table)-1)|128]
                v = span(codes, [e], f)
                out = (U32 * len(codes))()
                assert dequant(C.byref(v), out, len(codes)) == 0
                expected = [bits32(float(decode(x, f) * pow2(e - 127))) | (SIGN32 if x == 128 else 0) for x in codes]
                assert list(out) == expected, (f, e)
                checks["decoded_elements"] += len(codes)

        def verify_dot(a, b):
            total = Q(0)
            for j in range(a.count):
                e = int(a.scales[j // 32]) + int(b.scales[j // 32]) - 254
                total += decode(a.values[j], a.format) * decode(b.values[j], b.format) * pow2(e)
            result = U64(123)
            assert dot(C.byref(a), C.byref(b), C.byref(result)) == 0
            assert result.value == bits64(float(total)), (a.format, b.format, a.count, result.value, total)
            checks["exact_dots"] += 1

        for f in (0, 1):
            for g in (0, 1):
                for n in (0, 1, 31, 32, 33, 65, 127, 511):
                    for _ in range(16):
                        ns = (n + 31) // 32
                        vals = lambda fmt: [rng.randrange(len(TABLES[fmt])) | (rng.randrange(2) << 7) for _ in range(n)]
                        verify_dot(span(vals(f), [rng.randrange(255) for _ in range(ns)], f),
                                   span(vals(g), [rng.randrange(255) for _ in range(ns)], g))
        # Opposing extreme blocks cancel around a low-order block.
        for f, one in ((0, 0x38), (1, 0x3c)):
            codes = [one] + [0]*31
            negatives = [one | 128] + [0]*31
            verify_dot(span(codes + codes + negatives, [254, 127, 254], f),
                       span(codes*3, [254, 127, 254], f))
            max_code = (126, 123)[f]
            verify_dot(span([max_code]*32, [254], f), span([max_code]*32, [254], f))
            verify_dot(span([max_code|128]*32, [254], f), span([max_code]*32, [254], f))
            one_block = [one] + [0]*31
            three = (0x44, 0x42)[f]
            # Exact halfway between adjacent binary64 values with both
            # parities, mirrored across zero to check signed rounding.
            for sign in (0, 128):
                for addend in (one, three):
                    verify_dot(span([one | sign] + [0]*31 + [addend | sign], [127, 74], f),
                               span(one_block + [one], [127, 127], f))

        src, out, scales = (U32*2)(0x3f800000, 0x7f800000), (U8*2)(17, 18), (U8*1)(19)
        for args, expected in [((src, 2, out, 2, scales, 1, 0), -4),
                               ((src, 2, out, 1, scales, 1, 0), -3),
                               ((src, 2, out, 2, out, 1, 0), -2),
                               ((src, 2, out, 2, scales, 1, 2), -1),
                               ((src, (1 << 63), out, 2, scales, 1, 0), -1)]:
            assert quant(*args) == expected and list(out) == [17, 18] and list(scales) == [19]
            checks["error_cases"] += 1
        for codes, scales, f in [([0x7f], [127], 0), ([0x7c], [127], 1), ([1], [255], 0)]:
            v, good = span(codes, scales, f), span([1], [127], f)
            out32, out64 = U32(123), U64(456)
            assert dequant(C.byref(v), C.byref(out32), 1) == -4 and out32.value == 123
            assert dot(C.byref(v), C.byref(good), C.byref(out64)) == -4 and out64.value == 456
            checks["error_cases"] += 2
        assert quant(None, 0, None, 0, None, 0, 0) == 0
    print(json.dumps(checks))


if __name__ == "__main__":
    main()
