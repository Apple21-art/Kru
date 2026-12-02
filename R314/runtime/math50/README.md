# Kru R50 native exact arithmetic

`./kru math50-object build/libkru_math50.o` uses only pinned R0/R2 machine-byte images, checks their integrity and outputs a relocatable Linux x86-64 object. The normal build does NOT invoke C, Python, assembler or host linker.

- `kru_mp50.S`: first-party baseline x86-64 machine-code arithmetic source.
- `libkru_mp50.o.hex` and `.bundle.hex`: first-party literal native images reconstructed by R0/R2.
- `development_images.py`: optional release-builder tool; not part of the normal toolchain.
- `include/kru_mp50.h`, `include/kru_f8050.h`: experimental C-ABI reference contracts. Not Kru source types.
- `tests/math50`: independent arbitrary-precision integer and C long-double oracles, C ABI interop, and GMP performance comparison.

Resource contract: no heap allocations, syscalls, threads or unresolved symbols. Outputs and inputs must be valid spans with nonoverlapping destination; the buffer capacities are specified by `n`. Caller is responsible for provisioning them.

`./kru math50-test` runs the optional development oracle; needs a C compiler and Python only for testing. For speed comparison when GMP is installed: `python3 tests/math50/bench.py build/libkru_math50.so evidence/r50/my-gmp-benchmark.json` after externally linking the object as `.so`.

**NOT complete:** user source `.kru` cannot yet import this ABI, and binary128 / arbitrary-float arithmetic are not implemented.
