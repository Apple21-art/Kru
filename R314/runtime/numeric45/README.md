# Kru R45 CPU quota / SIMD broadcast extensions

**Experimental native numerical library. This is not the complete Kru source language.**

The public numerical ABI and overlap contract are unchanged from R44. The new
`kru_numeric45_quota_cpus()` returns `ceil(quota/period)` capped at 32, or `0`
for unlimited, unavailable or malformed Linux cgroup v2 `/sys/fs/cgroup/cpu.max`.
Only large (>262,143 element) AUTO-mode multi-core calls use the quota cap in
addition to the sched_getaffinity core count. Explicit threads remain an
operator override up to the affinity count (max 32). Reading quota on every
qualifying large call avoids a stale cache if a container's quota changes.
The file parsing syscall overhead and quota rounding can cost throughput;
measured gains are **not assumed** on every machine. This currently does not
support cgroup v1 nor arbitrary nested cgroup mount translation.

`kru_f64_{add,mul}_broadcast2_mt` now vectorizes valid 0/1-stride columns
with baseline SSE2 (2 doubles per iteration) and runtime-checked AVX2
(4 doubles per iteration). Data paths use unaligned loads and stores, preserve
input/output descriptors and support exact permitted output aliases. Other
positive strides use the original checked scalar fallback; dense same-shape
arrays use the existing SIMD/multicore kernels.

The source ledger is `kru_numeric45_parallel.S`. During development an
assembler and linker produce `libkru_numeric45.o`, which the development-only
freezer converts into pinned literal native byte images. Production Kru's
`numeric45-object` reconstructs **those exact bytes** with its first-party R0
and R2 images and SHA-256 checks; no GCC, assembler, Python, or dynamic loader
is invoked by the command. Optional tests use GNU binutils, GCC, Python, and
NumPy to independently verify the object.

```
./kru numeric45-object build/libkru_numeric45.o
./kru numeric45-test
python3 tests/numeric45/benchmark_views.py
python3 tests/numeric45/benchmark_quota.py
```

R45's x86-64 machine code is safe to run on baseline SSE2-compatible x86-64 CPUs;
AVX2 is only reached when detected. External code must still supply valid
mapped buffers for all declared capacities and avoid races; a checked numeric
ABI cannot validate memory provenance by itself.
