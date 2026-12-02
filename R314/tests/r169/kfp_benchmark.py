"""Native timing and deterministic heterogeneous-block quantization measurements."""
import argparse
import ctypes as C
import json
import math
import os
from pathlib import Path
import random
import statistics
import subprocess as S
import tempfile

from kfp import ROOT, U8, U32, U64, P32, View, bind, bits32, value32

OBSERVER = r"""
#define _GNU_SOURCE
#include <stddef.h>
#include <stdint.h>
#include <time.h>
#include "kru_kfp169.h"
typedef int (*dot)(const kru_kfp_view *, const kru_kfp_view *, uint64_t *);
static volatile uint64_t sink;
static uint64_t now(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC_RAW, &ts);
    return (uint64_t)ts.tv_sec * UINT64_C(1000000000) + ts.tv_nsec;
}
uint64_t batch(dot run, const kru_kfp_view *a, const kru_kfp_view *b, size_t repeat) {
    uint64_t out = 0, check = 0, start = now();
    for (size_t i = 0; i < repeat; ++i) {
        if (run(a, b, &out)) return UINT64_MAX;
        check ^= out;
    }
    uint64_t end = now();
    sink = check;
    return end - start;
}
"""


def load(obj, folder, name):
    out = folder / (name + ".so")
    S.run(["ld", "-shared", "-z", "noexecstack", "-o", out, obj], check=True)
    return C.CDLL(str(out))


def pack(lib, xs, fmt):
    count = len(xs)
    scale_bytes = lib.kru_kfp_scale_bytes(count)
    source = (U32 * count)(*map(bits32, xs))
    values, scales = (U8 * count)(), (U8 * scale_bytes)()
    assert lib.kru_kfp_quantize(source, count, values, count, scales, scale_bytes, fmt) == 0
    return View(values, count, scales, scale_bytes, count, fmt)


def errors(values, original):
    count = len(values)
    diff = [(x - y)**2 for x, y in zip(values, original)]
    block = [sum(diff[i:i + 32]) / sum(x * x for x in original[i:i + 32])
             for i in range(0, count, 32)]
    return dict(relative_rmse=math.sqrt(sum(diff) / sum(x * x for x in original)),
                mean_block_relative_rmse=math.sqrt(statistics.mean(block)),
                rounded_to_zero=sum(v == 0 and x != 0 for v, x in zip(values, original)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("object", type=Path)
    parser.add_argument("--baseline-object", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    cpu = min(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {cpu})
    rng = random.Random(169881)
    n = 4096
    xs = [value32(bits32(math.ldexp(rng.uniform(-1, 1), i % 41 - 20)))
          for i in range(n // 32) for _ in range(32)]
    ys = [value32(bits32(math.ldexp(rng.uniform(-1, 1), i % 29 - 14)))
          for i in range(n // 32) for _ in range(32)]
    with tempfile.TemporaryDirectory(prefix="kru-kfp-bench-") as tmp:
        tmp = Path(tmp)
        lib = load(args.object.resolve(), tmp, "kfp")
        bind(lib)
        baseline = load(args.baseline_object.resolve(), tmp, "prior") if args.baseline_object else lib
        bind(baseline)
        (tmp / "batch.c").write_text(OBSERVER)
        S.run(["cc", "-O2", "-fPIC", "-shared", "-I", ROOT / "include", tmp / "batch.c",
               "-o", tmp / "batch.so"], check=True)
        batch = C.CDLL(str(tmp / "batch.so")).batch
        dot_type = C.CFUNCTYPE(C.c_int, C.POINTER(View), C.POINTER(View), C.POINTER(U64))
        batch.argtypes = [dot_type, C.POINTER(View), C.POINTER(View), C.c_size_t]
        batch.restype = U64
        ns = []
        for f, g in [(0, 0), (0, 1), (1, 1)]:
            a, b = pack(lib, xs, f), pack(lib, ys, g)
            kernels = [dot_type(("kru_kfp_dot", dll)) for dll in [baseline, lib, lib]]
            samples = [[], [], []]
            for cycle in range(17):
                for j in range(3):
                    k = (cycle + j) % 3
                    result = batch(kernels[k], C.byref(a), C.byref(b), 256)
                    assert result < (1 << 64) - 1
                    if cycle > 1:
                        samples[k].append(result / (256 * n))
            ns.append(dict(formats=[f,g], median_ns_per_element=list(map(statistics.median, samples)),
                           samples_ns_per_element=samples))
        view = pack(lib, xs, 0)
        out = (U32 * n)()
        assert lib.kru_kfp_dequantize(C.byref(view), out, n) == 0
        kfp = errors(list(map(value32, out)), xs)
        # Native R49 format codec with one whole-array power-of-two scale.
        obj = tmp / "numeric49.o"
        S.run([ROOT / "kru", "runtime", "object", "numeric49", obj], check=True)
        prior = load(obj, tmp, "numeric49")
        q, d = prior.kru_lp49_f32_to_e4m3fn, prior.kru_lp49_e4m3fn_to_f32
        pfloat = C.POINTER(C.c_float)
        q.argtypes, d.argtypes = [pfloat, C.POINTER(U8), C.c_size_t], [C.POINTER(U8), pfloat, C.c_size_t]
        maxabs = max(map(abs, xs))
        scale = 2.0**math.ceil(math.log2(maxabs / 448))
        x, y, v = (C.c_float * n)(*[x / scale for x in xs]), (C.c_float * n)(), (U8 * n)()
        assert q(x, v, n) == d(v, y, n) == 0
        tensor = errors([v * scale for v in y], xs)
    result = dict(cpu=cpu, count=n, methods=["comparison_object", "candidate", "candidate_aa"],
                  timed="exact KFP dot, prepared buffers, single pinned core, 15 rotated samples",
                  quantization=dict(seed=169881, dataset="synthetic 32-element blocks with exponents cycling -20..20",
                                    block=kfp, tensor=tensor, fp32_bytes=4*n, fp8_plus_block_scales_bytes=n+n//32),
                  dot=ns)
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps({**result, "dot": [dict(formats=row["formats"],
                                           median_ns_per_element=row["median_ns_per_element"]) for row in ns]}))


if __name__ == "__main__":
    main()
