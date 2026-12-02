# Kru R48 native numerical views

This is first-party x86-64 assembly for checked NumPy-like 2D f64 addition/multiplication. The default R47 native compiler is unchanged. The R48 object is reconstructed from frozen R0/R2 machine images with `./kru numeric48-object OUT.o`; developers can independently rebuild its source through `as` and `ld -r` for comparison, but neither host tool is part of normal Kru builds.

`tests/numeric48/test_scaling_safety.py` checks 2D shapes, broadcasts, strides, exact and rejected partial aliases, uneven row chunks, SIMD fallback, and worker cleanup; `tests/numeric48/benchmark_views.py` runs paired 8 MiB–512 MiB preallocated benchmarks. Non-dense views may use worker clone stacks only after full pointer/capacity/alias validation. Scalar+contiguous paths skip row setup and use SSE2/AVX2 without materializing a full broadcast array.

See `R48_ENGINEERING_REPORT.md` for benchmark and verification evidence, and limitations before language integration.
