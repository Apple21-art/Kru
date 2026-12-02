# Kru R51 freestanding Karatsuba multiplication

`./kru math51-object build/libkru_mp51.o` reconstructs a frozen x86-64 ELF object byte-for-byte through Kru's pinned R0 and R2 byte-image stages. **No GCC, Clang, assembler, linker, Python, or third-party libraries are invoked during normal reconstruction.**

The active architecture-neutral numeric ABI is specified in `include/kru_mp51.h`. The *runtime* is first-party machine code, but **this is not yet ordinary `.kru` syntax**. The native CPU baseline is x86-64 SysV (Intel/AMD); ARM support remains unimplemented.

For the two equally sized unsigned little-endian limb arrays `a` and `b`:

- `kru_mp51_mul(a,b,out,n,scratch,scratch_count)` writes all `2*n` limbs of the exact product, then returns zero.
- `kru_mp51_scratch_limbs(n)` returns zero at `n <= 32`, or `8*n+64` at larger accepted widths. This is an intentionally conservative *linear-size* workspace bound, not a minimum.
- For `n > 32`, supply disjoint, caller-owned scratch memory with sufficient capacity. Small operands use R50's baseline schoolbook assembly. Large operands use recursively split Karatsuba with a tuned 16-limb leaf threshold.
- Failure codes: `-1` invalid pointer/span, `-2` disallowed overlap, `-4` inadequate scratch. Failure never modifies result or scratch.
- No allocation, syscall, runtime thread, external symbol, or dynamic dependency is used by the object. The caller owns every buffer.

Developer/reference files:

- `kru_mp51.S`: frozen x86-64 assembly source; native object is pinned by hashes.
- `karatsuba51.c`: readable **development reference** for Karatsuba logic, *not* part of normal builds.
- `development_assemble.py`: optional developer tool to regenerate the assembly from the reference and combine it with R50's hand-written schoolbook path. This DOES use the host C compiler for *development*; it is never called by Kru's normal build.
- `development_images.py`: developer-only R0/R2 image generator, never used during normal builds.
- `tests/math51`: full-width Python integer oracle, million-bit data tests, ABI and memory checks, paired GMP benchmark, and a C-native-call benchmark without Python inside timed calls. Development-only tests can use GCC/Clang, Python, GMP; these aren't runtime dependencies.

Check: `./kru math51-test`. Test data and reports in `evidence/r51`. The runtime's speed still trails GMP at very large widths; Toom-Cook/FFT and source-language integration remain unfinished.
