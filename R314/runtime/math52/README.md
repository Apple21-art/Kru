# R144 addition — exact near-radix reduction in the existing API

For n>=512, the existing equal-width `kru_mp52_mul` recognizes either operand
R-c, with R=2^(64n) and1<=c<2^64. It uses the exact identity(R-c)b=Rb-cb,
with a fused negative-carry low product, a c1 complement path and high-half
borrow-to-copy transition. It writes the same2n limbs. Inputs outside the
shape use the existing general algorithm.

The206-byte first prototype was refined to a412-byte final native helper;
current caller ledgers explicitly include `radix144.S`. All prior validation,
output atomicity and exact scratch query requirements remain, including on the
fast path. The helper does not touch scratch, but callers must still reserve
and provide it. No heap, scratch, helper stack or optional ISA is added.
This is variable-time arithmetic; no constant-time claim is made.

GMP's generic product and a GMP primitive implementation of the same identity
are separate comparators. Random dense inputs still lose to GMP. Read the R144
report for every result, failed dense experiments and benchmark limitations.
This is private engineering, not a new theorem or a Kru-Forge publication.

# R143 addition — checked rectangular multiplication

`kru_mp52_mul_rect(a, an, b, bn, out, out_capacity)` is now exported by both
math52 and bigint53 objects through `include/kru_mp52.h`. It computes unequal
lengths directly: exactly `an+bn` little-endian64-bit limbs for nonempty inputs.
The declared output capacity must not overlap either input span; input arrays
may overlap each other. Extra output capacity is untouched. Errors: -1 invalid
null/overflowing count/span, -2 overlap, -4 capacity too small. Errors do not
write output. Either zero length returns0 without memory access/output writes,
ignoring other arguments. Caller must provide valid mapped readable/writable
memory; arithmetic checks cannot establish memory mappings.

This is an explicit **basecase**, O(an*bn), zero-scratch API. Prefer the existing
accelerated equal-size `kru_mp52_mul` for large balanced operands. The new path
is especially useful for thin products such as1×N, eliminating square padding.
It is not new `.kru` BigInt syntax or a new multiplication algorithm. All new
production instructions are handwritten in `rect143.S`; normal R0/R2 image
reconstruction does not call a host compiler/assembler.

The following historical algorithm/API notes describe the existing equal-size
path; later bigint profiles include additional algorithm regimes.

# Kru R52 — deterministic native Toom-3 multiprecision multiplication

The **normal** `./kru math52-object OUTPUT.o` command reconstructs exact ELF64
relocatable bytes using Kru's pinned R0/R2 stages. GCC, an assembler, Python,
libc, GMP and LLVM are not needed. Native code is x86-64 SysV and works on Intel
and AMD x86-64 without extensions beyond the architectural baseline.

The ABI is `include/kru_mp52.h`, with three functions:

- `kru_mp52_scratch_limbs(n)` returns the **recursive exact limb reservation**
  required for a call with operand length `n`. At `n<=32` it returns 0; at
  oversized/invalid widths it returns 0 and the multiplication returns -1.
- `kru_mp52_mul(a, b, out, n, scratch, scratch_count)` multiplies `n` unsigned
  64-bit little-endian limbs by `n` limbs and writes **all 2n limbs** exactly.
  `n=0` accepts null pointers.

Failure codes: 0 success; -1 invalid count/pointer/span; -2 overlapping output or
scratch; -4 insufficient scratch. Error returns leave output unchanged. Inputs
may alias each other. Scratch and output must be separate from both inputs.
No hidden allocation, syscalls, heap, threads or imported symbols are present.
All scratch is caller owned, and the caller retains responsibility for its
allocation and release.

Algorithms: widths 0–32 limbs use schoolbook; 33–511 limbs use Karatsuba with
16-limb leaves; from 512 limbs a 3-way Toom-Cook multiplication evaluates at
`0`, `1`, `-1`, `2`, and infinity and interpolates exact nonnegative coefficients,
recursing into smaller instances. Divisions in interpolation are exact integers;
no floating point approximation occurs. The split supports uneven sizes.

**Important limitations**: The calculation is a native ABI, not yet direct `.kru`
BigInt syntax. No general multiprecision division or GMP parity is claimed.
Large values remain slower than GMP, especially beyond the FFT crossover.

Files:
- `toom52.c`: auditable development reference (C); it is **not invoked** by
  the normal Kru native object reconstruction. It was lowered into
  `kru_mp52.S` with GCC in the developer preparation process.
- `kru_mp52.S`: checked-in assembly source, not a runtime dependence.
- `libkru_mp52.o.hex` and `libkru_mp52.bundle.hex`: pinned object machine bytes
  used by R0/R2 respectively. The object is verified against its SHA-256 digest.
- `runtime/objects.tsv`: reproducible reconstruction via native bootstrap tools only.
- `tests/math52`: exact Python integer oracle, million-bit stress, C ABI and
  resource checks, optional GMP performance comparison, and ASan/UBSan audit
  of the development source.

Reproduce:

```sh
./kru native-bootstrap
./kru math52-object build/libkru_mp52.o
./kru math52-test
bash tests/unified37/no_host_tools.sh
```

The optional tests require development tools; the first two commands do not.
