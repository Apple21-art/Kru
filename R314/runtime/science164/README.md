# Native QR object

Six handwritten Linux x86-64 SysV/SSE2 binary64 entry points implement compact
unpivoted Householder QR, full-column-rank least squares, Q and Q-transpose
application, thin Q, and panel versions of the solve and application
operations. The panel operations reuse the same compact factors and accept
contiguous row-major right-hand sides. The [public header](../../include/kru_science164.h)
specifies workspace, statuses and the native caller-buffer ABI.
[R167 evidence](../../docs/evidence/r167/qr/README.md) records exact comparisons
with the original vector calls and native LAPACK measurements.

The panel operations share the reflector loops with factorization and thin Q.
Packed SSE2 tiles of eight, four and two columns use independent compensated
sums in each lane. The solve applies Q-transpose and performs triangular back
substitution with the same increasing-index arithmetic as the vector call.
A single scan and commit covers the whole output panel. All workspace is
caller-owned.

The R167 object is 6,312 bytes, including 4,976 text bytes and 56 read-only
data bytes. It has no imports, allocation, syscalls, writable static storage
or optional ISA. Maximum runtime stack use is 576 fixed bytes.

Normal builds reconstruct the pinned object and bundle images. Explicit
developer regeneration uses `python3 tools/development/build_science164.py`
with GNU as and strip. The freezer prints the registry row. The existing
`python3 tests/r164/qr_validate.py` verifies object reproduction and tests the
four original operations. C and LAPACK are used by development observers.
