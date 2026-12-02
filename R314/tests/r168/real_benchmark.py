"""Time compiled Kru scalar functions inside one native loop per sample."""
import argparse
import ctypes as C
import json
import os
from pathlib import Path
import random
import statistics
import subprocess
import tempfile

from real_accuracy import bits, compile_function


OBSERVER = r"""
#define _GNU_SOURCE
#include <stdint.h>
#include <stddef.h>
#include <time.h>
typedef uint64_t (*unary)(uint64_t);
static volatile uint64_t sink;
static uint64_t now(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC_RAW, &ts);
    return (uint64_t)ts.tv_sec * 1000000000u + ts.tv_nsec;
}
uint64_t batch(unary fn, const uint64_t *xs, size_t n, size_t repeat) {
    uint64_t accum=0, start=now();
    for (size_t i=0; i<repeat; ++i)
        for (size_t j=0; j<n; ++j)
            accum += fn(xs[j]);
    uint64_t elapsed=now()-start;
    sink=accum;
    return elapsed;
}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    cpu = min(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {cpu})
    cpu_name = next(line.split(":", 1)[1].strip() for line in Path("/proc/cpuinfo").read_text().splitlines()
                    if line.startswith("model name"))
    rng = random.Random(1680168)
    cases = [
        ("trig", ("sin", "cos", "tan"), "bounded", 1e6),
        ("hyperbolic", ("sinh", "cosh", "tanh"), "wide", 710.0),
        ("hyperbolic", ("sinh", "cosh", "tanh"), "small", 0.5),
    ]
    rows = []
    with tempfile.TemporaryDirectory(prefix="kru-real-time-") as tmp:
        d = Path(tmp)
        (d / "observer.c").write_text(OBSERVER)
        subprocess.run(["cc", "-O2", "-shared", "-fPIC", d / "observer.c", "-o", d / "observer.so"], check=True)
        batch = C.CDLL(str(d / "observer.so")).batch
        batch.argtypes = [C.CFUNCTYPE(C.c_uint64, C.c_uint64), C.POINTER(C.c_uint64), C.c_size_t, C.c_size_t]
        batch.restype = C.c_uint64
        for module, names, label, limit in cases:
            values = [bits(rng.uniform(-limit, limit)) for _ in range(4096)]
            xs = (C.c_uint64 * len(values))(*values)
            for name in names:
                baseline, old, old_size = compile_function(args.baseline.resolve(), d, module, name)
                candidate, new, new_size = compile_function(args.candidate.resolve(), d, module, name)
                funcs = [old, new, new]
                for fn in funcs:
                    batch(fn, xs, len(xs), 4)
                samples = [[], [], []]
                for trial in range(15):
                    for j in range(3):
                        k = (trial + j) % 3
                        samples[k].append(batch(funcs[k], xs, len(xs), 32) / (32 * len(xs)))
                medians = [statistics.median(x) for x in samples]
                rows.append(dict(function=name, workload=label, median_ns=dict(zip(("r167", "preview", "preview_aa"), medians)),
                                 r167_over_preview=medians[0] / medians[1], preview_aa_over_preview=medians[2] / medians[1],
                                 elf_bytes=[old_size, new_size], samples_ns=samples))
                baseline.close()
                candidate.close()
    args.output.write_text(json.dumps(dict(cpu=cpu, cpu_name=cpu_name, single_thread=True,
                                          measured="prepared native calls with a shared indirect-call loop", rows=rows), indent=2) + "\n")
    for row in rows:
        print(row["function"], row["workload"], {k: round(v,2) for k,v in row["median_ns"].items()},
              "baseline/preview", round(row["r167_over_preview"], 3))


if __name__ == "__main__":
    main()
