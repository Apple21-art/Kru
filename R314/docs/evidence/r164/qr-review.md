# R164 native QR review and evidence

The four exports in `include/kru_science164.h` are a native Linux x86-64 SysV
binary64 ABI over existing caller-owned contiguous arrays. They are not Kru
source-array syntax or a fabricated source-language container API. Production
code is the handwritten `runtime/science164/kru_science164.S`; the developer
freezer invokes GNU `as` and `strip` only. C appears only in the benchmark
observer. SciPy, NumPy, mpmath, LAPACK, libc and Python are test/measurement tools,
not production imports.

| Export | Result | Logical output doubles | Required workspace doubles |
|---|---|---:|---:|
| `kru_sci164_qr_factor` | Unpivoted compact Householder QR | `m*n` plus `n` tau | `m*n+n` |
| `kru_sci164_qr_solve` | Full-column-rank least-squares x | `n` | `m` |
| `kru_sci164_qr_apply` | Q b or Q-transpose b | `m` | `m` |
| `kru_sci164_qr_thin_q` | First n columns of Q | `m*n` | `m*n` |

Every operation requires `m >= n > 0`, binary64 row-major contiguous storage,
and pointers aligned to 8 bytes. Counts are unsigned `size_t` in doubles. The
common conservative dimension check requires `m*n+n <= SIZE_MAX/8` for all
operations, even when their individual workspace need is smaller. Multiplication,
byte-span conversion and pointer end additions are checked before input reads.
The caller supplies mapped storage for every declared span; there is no memory-map
query, allocation, system call, or attempt to infer pointer provenance.

All pairs of spans with at least one mutable member must be disjoint. A mutable
span means its **full declared capacity**, including unused tails. Read-only input
spans may overlap each other. Numerical outputs are committed only after all
arithmetic and finite checks succeed. On every error, outputs and inputs are
unchanged; workspace may have changed. Unused capacity tails are unchanged and
are not scanned for finiteness. Valid finite checks cover every element of every
logical input, including reflector storage not used by a particular operation.

Status 0 is success; -1 is invalid dimension/span/overflow/environment; -2 is
alias; -3 insufficient capacity; -4 nonfinite input; -5 an exactly zero R
diagonal in solve; -6 nonfinite arithmetic. No rank tolerance, rank estimate,
pivoting, condition estimate or rank-revealing claim is provided. A tiny nonzero
R diagonal is accepted and division overflow may subsequently produce -6. If
several preconditions fail, callers should not rely on error precedence.

The default IEEE control environment is explicit: round to nearest, all SSE
exceptions masked, DAZ and FTZ disabled. Other controls return -1. All incoming
sticky flags are allowed. The entire incoming MXCSR is restored on every return,
including error returns after arithmetic. Inputs must have the documented compact
factor form; checking its mathematical provenance is the caller's responsibility.

## Numerical review

The compact form has unit implicit reflector heads, with
`Q = H0 H1 ... H(n-1)` and `Hk = I - tau[k] v[k] v[k]^T`. A nonzero active column
uses `beta = -copysign(norm, alpha)`. A maximum-magnitude scale and compensated
sum of normalized squares avoid squaring original magnitudes. Reflector tails
are computed as `(x/scale)/(alpha/scale-beta/scale)`, avoiding construction of
an overflowing `beta-alpha`. A completely zero column segment has tau zero and
retains the diagonal signed zero. A scalar nonzero segment can have tau two;
raw QR storage can therefore differ from LAPACK's convention while representing
the same A. Rank-deficient factorization succeeds; solve only rejects exact zero
diagonal values.

Trailing updates, applications and back substitution use compensated dot sums
but do not scale every product or sum. Finite inputs can return -6 when an
intermediate overflows, even if a different algebraic rearrangement could remain
finite. A column whose norm exceeds maximum binary64 also returns -6. Underflow
is accepted; there is no claim of uniform relative accuracy near zero.

`qr-reference.json` records 39 deterministic cases: scalar, square, tall,
random, zero, signed-zero, identity, exact deficiency, zero leading segments,
Vandermonde, mixed 1e200/1e-200 columns, ill-conditioned singular spectra,
large/small/subnormal scales. It checks reconstruction, orthogonality, solve
against independent SciPy LAPACK DGELS, and thin-Q/apply against independent
LAPACK DORGQR/DORMQR operating on the stored compact factors. Maximum scaled
Frobenius reconstruction error is 4.281e-15, orthogonality 3.222e-15, thin-Q
LAPACK difference 1.472e-15 and apply difference 2.129e-15.

Four 110-decimal-digit mpmath checks evaluate the exact stored binary64 factors
without an overflowing binary64 norm. The 1e200 and 1e-200 reconstruction errors
are below 1.85e-16 relative max norm; a scale of minimum-normal/8 gives 2.572e-15.
At only eight minimum subnormal units, relative reconstruction error is 0.06951,
while Q orthogonality is 2.466e-16. This visible limitation comes from binary64
quantization of subnormal input/output entries. The bound includes eight minimum
subnormal units at the input scale; this case is not evidence of ordinary
relative precision. A naive unscaled square-and-sum norm is a negative control
that overflows on 1e200 while native scaled factorization succeeds. Two finite
extreme matrices return the documented -6 atomically.

## Memory, machine-state and object audit

`qr-contract.json` records 211 error/atomicity cases, 18 mutable/input-tail
checks, three permitted read-only overlap cases, eight exact-sized page-boundary
operations, and 1,750 register/MXCSR observations. Every operation has each input,
output and workspace placed immediately after an inaccessible page and separately
immediately before one. The solve/apply workspaces and outputs use their own exact
sizes, rather than reusing oversized factor storage. One-double out-of-bounds
negative controls fault with SIGSEGV in isolated children at both boundaries.

The observer seeds rbp, rbx and r12-r15, and compares the whole MXCSR on every
status class. All 64 incoming sticky-flag combinations plus six rejected control
settings are tested. A deliberately corrupting test callee produces bitmask 127,
proving detection of all six register corruptions plus MXCSR corruption. The
observer is development-only and does not enter the production object.

`qr-audit.json` reproduces the frozen object byte for byte from assembly using
as/strip only. The object is 3,744 bytes, with 2,585 `.text` bytes, 40 `.rodata`
bytes, no writable static storage, exactly four defined public exports and zero
undefined symbols. Instruction inspection allows only baseline x86-64 integer
and SSE/SSE2 instructions; no optional ISA or syscall instructions occur.

Each entry pushes six nonvolatile registers (48 bytes) and subtracts 520 bytes:
568 bytes below entry rsp. The only calls target `.Lspan` and `.Lfinite`, neither
of which pushes, allocates or calls another routine. Their return addresses add
eight bytes, so maximum runtime stack use is 576 bytes below entry rsp, independent
of dimensions. The sole epilogue adds 520 then pops the six saved registers.
Locals occupy rbp-48 through rbp-240, at most five 24-byte span descriptors occupy
rbp-512 through rbp-393, saved registers occupy rbp-8 through rbp-40, and the frame
ends at rbp-560. These regions do not overlap. There is no recursion or variable
stack allocation. Internal call sites have SysV 16-byte alignment.

## Reproduction and benchmark boundary

Run `python3 tests/r164/qr_validate.py --evidence docs/evidence/r164` for a fresh
pinned-object load, observer assembly/link, contract/reference/audit tests and
untimed native LAPACK observer check. `--object PATH` instead validates a runtime-
emitted object. The source and test hashes are in `qr-identity.json`; the object
SHA-256 is `79eaafaaaec2ad4813b3be4b89b08b6d87eed6498de6acb9e0ba1f62b457f4f6`.
Normal runtime object delivery consumes the frozen images and requires no GNU
assembler, C compiler, LLVM, Python or scientific libraries. Runtime registry
integration and R0/R2 reconstruction are the integration owner's separate checks.

`qr_benchmark.c` makes direct native calls on both sides. The baseline is native
LAPACK DGEQRF, DORGQR, DORMQR and DTRTRS, using matching shapes, identical binary64
inputs, one thread, preallocated workspace and identical compact factors for
apply/solve/thin-Q. Factor inputs are prepacked outside timing; each timed LAPACK
factor/thin-Q includes its required destructive-input copy and each apply/solve
includes the b copy. Native calls include span/alias/finiteness/environment
validation, workspace copying and atomic output commit. LAPACK uses column-major
storage while native uses its public row-major ABI; these are API-level timings,
not equal-instruction kernel comparisons. Allocation, Python dispatch and layout
packing are outside both timings. Batches alternate order; raw sorted samples and
medians are reported. No SciPy/Python wrapper kernel-win claim is made.

`qr-benchmark.json` presently contains only the numerical observer checks (zero
timed iterations), passing on 8x4, 32x16, 64x32 and 128x32 with maximum difference
1.142e-15. The integration owner runs the final serial benchmark with
`python3 tests/r164/qr_benchmark.py --run`; performance conclusions must use that
separate evidence, not these untimed checks.


The final serial timing report is `qr-performance.json` (1000 calls per batch,
seven samples, one pinned logical CPU). `qr-performance-pilot.json` retains the
initial shorter timed run, while `qr-benchmark.json` retains untimed observer
agreement. The final independent review is `review-qr/REPORT.md`, with its own
high-precision and protected-input harness. Actual latency ratios, including
larger-shape losses, appear in the engineering report.
