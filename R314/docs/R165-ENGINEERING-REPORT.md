# Kru R165 engineering report

Private Linux x86-64 build, November 2026.

## Native compiler and recovery

The public CLI and source resolver now run as freestanding x86-64 assembly.
They handle source imports, local and standard library resolution, typed and
untyped IR exports, direct and linked compilation, object emission, run/check,
numeric streaming, bootstrap and the 15 pinned runtime object families.
Standalone stages exchange intermediate data through anonymous file descriptors.
The driver verifies the executable and source witnesses used by a build.
Fused builds verify the three compiler source bundles and fused executable.
The R0 fused recovery chunks are verified when used for recovery and on explicit
bootstrap. Bootstrap also reproduces the driver and verifies the R0/R2 fixed point.
The historical developer test runners in the Working Kit still use Bash. Daily
contains no shell scripts and production commands have no shell fallback.

The resolver keeps module-local aliases and rejects cycles, namespace spoofing
and malformed aliases. It holds checked source snapshots and grows its rewrite
buffers only when required. A transient alias expansion can exceed the final
16 MiB output cap. Final source remains bounded at 16 MiB. The release resolver
and driver occupy 12,711 and 33,480 bytes respectively. User-visible outputs
publish atomically after successful compilation. Archive trust starts with an
external digest or signature and a trusted installation directory.

## Build latency and memory

Paired full rebuilds on one AMD EPYC 9V74 logical CPU. Each sample includes
process launch, verification and atomic output publication. Hot runs use 15
samples per case and profile. Empty-cache and eviction-requested runs use nine.
R164 was repeated as an A/A control. CPU-intensive qualification on the same
host used other logical CPUs during the final build timing. Page eviction used
POSIX_FADV_DONTNEED and does not establish physical cold-storage latency.
Empty cache refers to the compiler's build directory.

| Source workload | Hot R164 → R165 | Empty cache R164 → R165 | Eviction requested R164 → R165 | Median max RSS R164 → R165 |
|---|---:|---:|---:|---:|
| Tiny, no imports | 2.80 → 2.52 ms | 2.41 → 2.42 ms | 3.95 → 4.11 ms | 512 → 512 KiB |
| Tiny, local import | 24.20 → 3.43 ms | 22.80 → 3.14 ms | 23.81 → 5.01 ms | 2,432 → 512 KiB |
| All 67 scalar APIs, imports | 130.48 → 30.79 ms | 130.40 → 30.20 ms | 132.10 → 32.37 ms | 2,432 → 1,920 KiB |
| All 67, identical flattened input | 26.02 → 29.22 ms | 25.70 → 26.87 ms | 26.28 → 28.47 ms | 1,920 → 1,920 KiB |
| 256 functions | 4.71 → 4.58 ms | 4.51 → 4.36 ms | 5.72 → 5.84 ms | 1,152 → 1,152 KiB |
| Complex imports | 49.12 → 9.29 ms | 45.22 → 8.28 ms | 46.98 → 10.77 ms | 2,432 → 768 KiB |

RSS is the Linux wait4 maximum for an individual process in the build tree,
rather than the sum across simultaneous processes. The imported all67 source
build remains above 2 ms. The identical flattened input shows that compiler work
after resolution accounts for most of the remaining time. Raw measurements,
percentiles, all A/A samples and emitted ELF identities are in
[evidence/r165/end-to-end.json](evidence/r165/end-to-end.json).

## Selective math execution and installed size

The pack shrank from 88,816 to 87,792 bytes and retains 162 function stencils.
Its 13,704-byte loader reads selected entries and their dependency closure,
verifies Merkle proofs against an embedded root, and patches relocations into an
arena before marking code read-execute. The audited abs call loaded one stencil
using three preads and 425 requested bytes, with a 4 KiB executable arena.
The audit uses an instrumented loader and verifies outputs and emitted ELF bytes
against the shipped loader. The uninstrumented median hot launch was 0.220 ms
for abs and 0.877 ms for the precompiled all67 root. Eviction-requested medians
were 0.661 ms and 1.559 ms. Source imports still compile source.

| Artifact | R164 | R165 |
|---|---:|---:|
| Daily ZIP | 708,553 bytes | 804,575 bytes |
| Daily production payload | 3,093,402 bytes | 3,602,973 bytes |
| Math pack | 88,816 bytes | 87,792 bytes |
| QR runtime object | 3,744 bytes | 3,976 bytes |

Daily grew because it ships additional pinned native recovery witnesses and
orchestration code. It has 172 production files, down from 173. The separate
image-only developer deployment supports plain builds with 121,160 bytes for
the direct profile or 148,776 bytes for the linked profile, excluding manifests
and documentation. It omits standard imports and bootstrap recovery.
See [pack measurements](evidence/r165/pack-costs.json) and
[read and memory audit](evidence/r165/pack-io.json).

## Math kernels

The Machine IR backend now selects SSE2 arithmetic directly from GPR or spill
operands. Kru complex multiply and divide use fewer operations in the compensated
product and exponent scaling while preserving the binary64 contract. R165
matched 47,580 R164 outputs and ran 83,726 high-precision comparisons. Median
multiply went from 160.30 to 123.19 ns, divide from 237.84 to 171.48 ns, and norm
from 61.42 to 60.00 ns. The same-harness C11 peers took 2.51, 4.54 and 5.32 ns.
The multiply peer used separate multiply and add/subtract instructions with FP
contraction disabled. The emitted multiply fixture grew from 9,369 to 11,760
bytes. See [complex timings](evidence/r165/complex/benchmark.json).

The assembly QR runtime walks rows contiguously and updates four columns in the
compensated reflector kernel. Thin Q skips applications to columns known to be
zero. The differential corpus passed 431 exact output/status cases, 24
guard-page operations and 960 ABI and MXCSR checks. At 64×32, factorization fell
from 120.09 to 47.14 µs and thin Q from 205.09 to 38.28 µs. At 128×32 they fell
from 270.10 to 108.83 µs and from 526.87 to 93.12 µs. R165 beat the measured
reference LAPACK in all five timings at 8×4. LAPACK still led in both 64×32
and 128×32 factorization and thin Q. The evidence covers six shapes and records
the reference library identities and duplicate R165 controls.
See [QR timings](evidence/r165/qr/benchmark.json).

## Qualification

The Daily extraction completed 86 monitored commands and 268 native process
launches with PATH=/nonexistent and no denials. The observer denied a deliberate
Bash launch in the deployment gate. Recovery rebuilt 11 deleted executables
and repaired 11 corrupted caches. Twelve resolver/source tamper controls
preserved existing outputs. The independently reviewed driver passed 41
commands, including malformed metadata, closed descriptors and stale temporary
files. The independent resolver review covered 81 checks. All 123 maintained regression groups passed across the preserved 119-group
prefix and final four-group rerun. The last change restored the diagnostic for
exceeding the existing 256-module cap. All 20 showcases passed on the final
image. See [the combined regression record](evidence/r165/regression-combined.json).

Daily SHA-256
`6823ce66280eb30b2528f3edce01fa00a6d2936276998786468308a03db99bf9`.
