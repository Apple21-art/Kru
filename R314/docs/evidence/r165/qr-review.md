# R165 native QR implementation and untimed qualification

The public binary64 ABI, four export names, caller workspace sizes, span and
capacity checks, numerical output atomicity, exact-zero solve rank rule, MXCSR
requirements and preservation, scaled Householder construction, and documented
intermediate-overflow limitations remain as described in the R164 header/review.
No heap allocation, imports, syscalls, writable static storage, dynamic stack
storage, optional ISA, C originator or host numerical dependency was introduced.

## Actual LAPACK branch inspection

`qr/qr-profile.json` records direct ILAENV calls and disassembly call targets in
the linked native LAPACK 3.12.1 library, SHA-256
`7efae004d2cafae3d37c7690bbf3c1ad9e4cd01db01c125755d2db74f7a565b1`.
DGEQRF and DORGQR use block size 32 and crossover 128. Every previously timed
shape (8x4, 32x16, 64x32, 128x32) therefore follows the unblocked DGEQR2/DORG2R
path. Even the new 65x33 and 128x64 cases remain below the crossover; 256x160 can
take the blocked path with sufficient workspace. A block-size query alone is
insufficient to identify the path. The old gap cannot be explained by blocked
LAPACK at the previously timed shapes.

The native R164 assembly separately traversed each strided row-major column for
every dot and update, recomputing row indices with integer multiplication inside
both loops. Thin-Q also processed identity columns whose active parts were still
zero. The inspection is untimed; it does not substitute for a CPU profile or
the integration owner's serial native timing.

## Implementation

Factor trailing updates and thin-Q now share a four-column kernel. Two packed
binary64 SSE2 sums and two independent packed compensation vectors use each
reflector load for four adjacent matrix columns. Each lane follows exactly the
original increasing-row Kahan operations, then its original tau multiplication
and update; there is no horizontal reduction, reassociation, FMA or changed norm
construction. One to three remaining columns use the scalar kernel. Packed
loads and stores occur only when four logical columns remain.

Norm phases, scalar applications and updates walk precomputed byte strides.
Reverse thin-Q starts at output column k: columns j<k are still identity columns
with an exactly zero active portion, so applying Hk leaves them unchanged. This
avoids the original redundant zero dot/update traversals. Solve continues to
apply Q-transpose and use the original compensated back-substitution order.

Finite scans inspect pairs with SSE2 integer exponent masks, compare the high
32-bit exponent fields, and check one scalar tail when needed. No floating-point
comparison or arithmetic is used by these scans, including for signaling NaNs.
The pair load requires two remaining logical elements and cannot read a declared
capacity tail. Existing span/alias validation and the sole output commit paths
were retained. All arithmetic stays in caller workspace until final finite checks
succeed.

## Numerical and contract evidence

New tests were run against the immutable R164 implementation before production
edits. The final stripped R165 object was then validated afresh.

| Observer | Result |
|---|---|
| Existing `qr_validate.py --object` | 211 error/atomicity cases, 18 input/capacity-tail checks, 3 allowed read-only overlap cases, 8 exact-page-boundary operations, 1,750 register/MXCSR observations, 39 numerical matrices, 4 original 110-digit checks and untimed direct LAPACK agreement |
| New R164 differential | 431 matrices; factor, thin-Q, solve and both apply orientations have identical status and output bytes over the tested inputs |
| New awkward-shape boundaries | 24 exact-sized protected-page operations and 78 short-capacity/alias/atomicity checks on 17x9, 31x17, 65x33 |
| New packed-path ABI observer | 960 observations on those awkward shapes, all 64 incoming sticky-flag combinations, all four exports and both apply orientations |
| New 140-digit oracle | 6 matrices: 17x9 at 1e200, 1e-200, minimum-normal/8 and eight minimum-subnormal units, plus 31x17 and 65x33 at ordinary scale |
| Original independent review harness | 73 protected-input precondition probes, 19 independently reconstructed matrices, 7 arithmetic/solve probes, 30 signaling-NaN logical-slot probes; no unresolved findings |

`qr/qr-extended.json` includes individual shape/scale statuses and high-precision
errors. The differential corpus covers all shapes up to 21x21, awkward larger
tails through 129x65, zero and signed-zero matrices, exact deficiency, identity,
mixed columns from 1e-250 to 1e250, Vandermonde matrices, subnormals and range
errors. This is measured exact parity over a corpus, not an all-input proof.
The per-lane row schedule was intentionally retained; no claim is made that
generic blocked QR or a different reduction schedule is bitwise interchangeable.

The new 17x9 extreme-scale high-precision reconstruction errors are 1.227e-15 at
1e200, 4.559e-16 at 1e-200, and 1.599e-14 at minimum-normal/8. At only eight
minimum-subnormal units the error is 0.7004 relative to the largest input entry;
the explicit absolute quantization allowance is essential. Orthogonality stays
below 6.14e-16 on all six new matrices. These values are identical to the baseline
corpus results; no stronger subnormal relative-accuracy claim is warranted.

`tests/r165/qr_independent.py` executes the original independent R164 harness
without changing its probes. It adapts only repository/output paths, explicit
object loading and the expected SHA-256, and writes fresh R165 results in
`qr/review-qr/results.json`. The original R164 evidence was not overwritten.

## Object and stack

Frozen object SHA-256:
`9a17b737ec3a0fe8de4037b2142fccd253aa18316449dd66a6888bab844da08f`.
The object is 3,976 bytes, including 2,782 text bytes and 56 read-only data bytes:
232 object bytes more than R164. It has exactly four defined exports and zero
undefined symbols, zero writable storage and no optional ISA instructions.
GNU as/strip reproduces both frozen images byte for byte.

The six-register entry save and constant 520-byte allocation remain unchanged:
568 bytes below entry rsp, or 576 including the return address of either leaf
helper. No new stack locals, calls, recursion or variable allocation were added.

The only existing test edit is the `tests/r164/qr_audit.py` ISA allowlist addition
of `movupd`, `mulpd`, `addpd`, `subpd`, `unpcklpd`, `movdqa`, `movdqu`, `pand`,
`pcmpeqd`, and `pmovmskb`. These are baseline SSE2 instructions. All prior
undefined-symbol, writable-storage, instruction-set and fixed-stack assertions
remain in force.

## Reproduction and timing boundary

With the developer tools and Python scientific observers available:

```sh
python3 tools/development/build_science164.py
python3 tests/r164/qr_validate.py --evidence docs/evidence/r165/qr
python3 tests/r165/qr_profile.py
python3 tests/r165/qr_extended.py --object /path/to/frozen-object.o
python3 tests/r165/qr_independent.py --object /path/to/frozen-object.o --sha256 9a17b737ec3a0fe8de4037b2142fccd253aa18316449dd66a6888bab844da08f --evidence docs/evidence/r165/qr/review-qr
```

No qualification benchmark was run by the QR implementation worker while other
workers were active. Performance conclusions belong to the final serial native
R164/R165/LAPACK measurements, including all preselected shapes and losses.
