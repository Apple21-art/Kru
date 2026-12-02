# Independent final native QR review

Result: **no unresolved critical or important findings within the scope below**.
Production source and public ABI were not modified. No benchmark was run.

Reviewed `runtime/science164/kru_science164.S`,
`include/kru_science164.h`, `docs/evidence/r164/qr-review.md`, and the existing
contract/reference observers. The new observer does not import or rerun those
observers and does not use SciPy/LAPACK as its numerical oracle. It decodes and
links a fresh copy of frozen object SHA-256
`79eaafaaaec2ad4813b3be4b89b08b6d87eed6498de6acb9e0ba1f62b457f4f6`.
Assembly/header hashes and individual observations are in `results.json`.

## New focused observations

`independent_qr_review.py` completed successfully with:

| Observation | Count | What it establishes |
|---|---:|---|
| Fault-isolated precondition probes | 73 | Dimension/product/addition/byte-bound rejection, every capacity's high-count rejection, and end-address wrap for every span role, before protected inputs are read |
| Independently reconstructed matrices | 19 | Scaled Householder factor reconstruction, orthogonality, thin Q, both apply orientations, and logical capacity tails |
| Arithmetic/solve probes | 7 | Six atomic arithmetic errors at distinct stages, plus success with a nonzero minimum-subnormal diagonal |
| Signaling-NaN logical-slot probes | 30 | Every QR/tau/b slot in a 3-by-2 case is checked even when the arithmetic would ignore it, with input payloads and outputs unchanged |
| Inaccessible-page negative control | 1 | A direct read of the protected input page faults with SIGSEGV |

The 73 validation probes execute in separate children with actual `PROT_NONE`
input storage. They distinguish multiplication overflow from **addition-only**
overflow: `(SIZE_MAX,1)` and `(2^63-1,2)` have representable `m*n` but overflowing
`m*n+n`. Separate tests exercise a representable sum that exceeds `SIZE_MAX/8`
only because of `+n`. Just-below-limit dimensions return insufficient capacity,
showing the boundary is accepted for all four operations without accessing their
inputs. Every output/workspace capacity (including factor tau) is tested at
`SIZE_MAX/8`, `SIZE_MAX/8+1`, and `SIZE_MAX`; the first exercises pointer-end carry
on ordinary nonzero aligned buffers, and the latter two exercise count rejection.
Every pointer role is separately tested at aligned address `SIZE_MAX-7`.

The independent numerical oracle forms all reflectors and their products directly
with 180-digit mpmath arithmetic from the stored binary64 factors. The new inputs
include positive/negative vectors `[1.2e308, 8e307]`, whose norm is finite while
forming `alpha-beta` in binary64 would overflow; mixed `1e308` and `1e-250`
columns; maximum finite scalar values; minimum-subnormal scalar values; signed
zero; exact zero final columns; cancellation; and six random matrices scaled by
powers of two from exponent -1000 through 900. Reconstruction bounds include
absolute subnormal quantization rather than claiming uniform relative accuracy.
Thin Q and both Q/apply orientations are compared against the high-precision
reflector product, with tails checked after each successful call.

Arithmetic atomicity is tested after the first factor column has succeeded and
the second norm overflows; during a trailing dot/update; during both orientations
of a valid scalar reflector application; before back substitution; and during
division by a tiny **nonzero** R diagonal. The same minimum-subnormal diagonal
succeeds when the right-hand side is also minimum-subnormal, distinguishing exact
zero rejection from a rank tolerance.

## Source reasoning

* `.Lsetup` checks `n != 0` and unsigned `m >= n`, uses unsigned `mul` with a
  high-half check, then tests carry from `add m*n,n`, then compares that sum
  against `0x1fffffffffffffff`. This common gate covers all exports. Bounds on
  later row/index/stride expressions follow from the same gate.
* Every logical input and full declared mutable capacity becomes a span before
  `.Lvalidated_spans` performs any input scan. `.Lspan` rejects null/unaligned
  pointers, count-to-byte overflow, and unsigned pointer-end carry. Pairwise
  half-open overlap checks use the complete mutable capacities and allow pairs
  of read-only spans to overlap. No memory-map/provenance validation is promised.
* `.Lfinite` uses integer exponent tests over entire logical input counts. All
  arithmetic is confined to workspace until `.Lfinite` has checked the completed
  factor, reflected output, or back-substituted result. Factor QR and tau are
  committed only after the combined workspace scan succeeds. This supports the
  stated output atomicity; workspace mutation on error remains allowed.
* Scaled squares use a maximum-magnitude scale and compensated accumulation.
  The normalized reflector denominator avoids materializing `beta-alpha`.
  Nonzero scaled columns have norm at least one in scaled units and a nonzero
  finite normalized denominator; completely zero segments bypass division.
  Beta overflow is explicitly rejected, and final scans reject nonfinite update
  or solve results. The code implements unpivoted row-major compact QR with
  forward reflectors for Q-transpose and reverse reflectors for Q.
* Six pushes consume 48 bytes; subtracting 520 gives 568 bytes below entry rsp.
  Only `.Lspan` and `.Lfinite` are called, and neither allocates nor calls another
  routine, so their return address gives a 576-byte maximum independent of
  dimensions. Span descriptors, locals, and saved registers occupy disjoint
  regions. The shared epilogue restores saved registers, rsp, and the complete
  incoming MXCSR on all return paths. This review inspected that structure; it
  does not claim a new independent register/MXCSR observer execution.

## Limits and reproduction

A valid scalar compact reflector `qr=[-1], tau=[2]` with `b=[DBL_MAX]` returns
`-6` even though exact Qb is finite: the unscaled `tau*dot` overflows. Both
orientations preserve outputs. This is consistent with the header's explicit
intermediate-overflow limitation. The review found no basis for a stronger
accuracy, rank-revealing, or range claim. General least-squares numerical accuracy,
the full alias matrix, all status/MXCSR combinations, baseline ISA/object audit,
and performance remain covered by the separate existing observers and integration
checks; this independent pass does not relabel those results as new coverage.

Reproduce from repository root using the development Python with NumPy and mpmath
available:

```sh
python3 docs/evidence/r164/review-qr/independent_qr_review.py
```

The observer needs `ld`, creates temporary object/shared-library files only under
this review directory, removes them at completion, and writes `results.json`.
