# Kru R296 — optimize the native path; keep the competitor target blocked

**The requested target is not achieved.** The final finite GCC scorecard has
**11 losses, 5 unresolved cases and 0 runtime wins over both
GCC configurations by more than 5%. Clang has no executable driver in this
environment and was not measured. No claim of beating Clang is made.

The target is now recorded as an explicit blocked acceptance gate, separate
from compiler semantic correctness and v1 readiness. A finite workload gate
can guide engineering; even passing it would not prove strict superiority
for every possible program and metric. This release improves the actual
native compiler and publishes the losses rather than calling a few wins
universal success.

## Implemented in the assembly compiler

R296 upgrades the existing scalar SSA emitter with:

- **Typed pure constant evaluation** over literal-backed SSA definitions.
  Arithmetic wraps in i32/u32/i64/u64 width; signed/unsigned comparisons keep
  their proper meaning. GETC/PUTC retain lexical effects. Invalid shifts are
  never folded away, even when their result is unused.
- **Constant rematerialization:** constants do not occupy persistent GPRs or
  spill slots. Immediate encodings are used only when imm8/imm32 sign
  extension represents the full operand exactly. Large constants use a
  full-width load. Known valid shifts use immediate forms and omit runtime
  count checks; variable counts retain strict trapping checks.
- **Destination-aware instruction selection:** ALU instructions target the
  allocated destination GPR; supported spill operands address their stack
  homes directly. Commutative literal inputs select the immediate position.
  Comparisons use an existing LHS register and reverse signed/unsigned
  conditions correctly when commuting a literal LHS.
- **Predicate fusion:** sole-use same-block comparisons feed BRZ through
  flags without storing a temporary boolean. EQ(predicate,0/1) chains
  invert/preserve the underlying predicate when intervening records emit
  no instructions. Use proofs include incoming PHI operands. A branch
  leader reached from another predecessor cannot borrow stale flags.
- **Physical transfer/layout improvements:** direct GPR/stack/constant PHI
  moves avoid unnecessary RAX shuttles; copy cycles still use a protected
  temporary. Transfers to the next emitted block fall through. Copy-free
  false edges branch directly to their final block; critical edges retain
  explicit predecessor-specific transfers. Known branches select an edge.
- **Audit version 2:** the existing allocation export explicitly distinguishes
  rematerialized constants (location 254) and branch-only predicate nodes
  (253) from actual GPR/spill assignments. Independent checking proves
  these new classes from canonical typed SSA. Canonical SSA is unchanged.
- **Compiler footprint cleanup:** superseded unreachable scalar selector
  code was removed after replacing it, rather than keeping a second
  permanently active selector.

All production implementation remains first-party freestanding x86-64
assembly and Linux syscalls. GCC/C/Python/shell are reference or development
tools only; no competitor backend is hidden inside `kru cfg-native`.
Normal `kru build` remains compatible; the mature backend is retained.

## Stronger competitor experiment

The 16-case scorecard includes additions specifically capable of revealing
losses: affine recurrences, idempotent AND/OR, repeated XOR, rotations,
32/64-bit linear congruential generators, bit mixing and unpredictable CFGs.
Added kernels check their full final integer value against an independent
Python expectation, not just its low-byte process exit value.

Each route has **24 warm interleaved rounds**, with deterministic randomized
order. GCC -O2 and -O3 receive freestanding baseline-ISA C, no stack protector,
no unwind metadata, no libc, compact ELF layout (`-z noseparate-code`) and
stripping. This avoids claiming wins merely because a competitor uses a
padded default ELF. Full wall time and child CPU time, P95 and raw samples
are retained. Measurements ran on an AMD EPYC 9V74 host, not the user's PC.

Runtime verdicts compare default R296 to the faster of GCC -O2/-O3. A 5%
band means **unresolved**, not a declared tie or a win. Short startup-dominated
programs and host scheduling are especially noisy. The gate remains blocked
for any loss, unresolved case or required unmeasured category.

| Workload | R296 ms | R295 ms | GCC O2 ms | GCC O3 ms | Runtime verdict | ELF bytes, Kru / smallest GCC | Text bytes, Kru / smallest GCC |
|---|---:|---:|---:|---:|---|---:|---:|
| branch | 0.276 | 0.301 | 0.270 | 0.267 | within 5% / unresolved | 379 / 488 | 123 / 99 |
| loop | 0.796 | 1.519 | 0.659 | 0.676 | loss | 395 / 480 | 139 / 92 |
| xorshift | 1.227 | 1.683 | 1.226 | 1.231 | within 5% / unresolved | 419 / 512 | 163 / 106 |
| pressure | 0.976 | 0.962 | 0.999 | 1.001 | within 5% / unresolved | 950 / 1080 | 694 / 675 |
| affine_add32 | 0.309 | 0.493 | 0.250 | 0.226 | loss | 419 / 440 | 163 / 54 |
| affine_add64 | 0.354 | 0.670 | 0.237 | 0.270 | loss | 440 / 440 | 184 / 52 |
| lcg32 | 0.614 | 0.710 | 0.644 | 0.645 | within 5% / unresolved | 431 / 488 | 175 / 97 |
| lcg64 | 0.550 | 1.421 | 0.512 | 0.529 | loss | 461 / 512 | 205 / 126 |
| bitmix32 | 0.580 | 0.666 | 0.535 | 0.505 | loss | 431 / 520 | 175 / 117 |
| bitmix64 | 0.637 | 0.899 | 0.610 | 0.627 | within 5% / unresolved | 459 / 560 | 203 / 152 |
| idempotent_and32 | 0.380 | 0.620 | 0.295 | 0.312 | loss | 422 / 440 | 166 / 54 |
| idempotent_or64 | 0.369 | 0.890 | 0.257 | 0.226 | loss | 445 / 440 | 189 / 52 |
| xor_repeated32 | 0.373 | 0.544 | 0.348 | 0.331 | loss | 422 / 480 | 166 / 94 |
| rotate32 | 0.375 | 0.588 | 0.254 | 0.257 | loss | 431 / 480 | 175 / 92 |
| rotate64 | 0.371 | 0.627 | 0.307 | 0.289 | loss | 448 / 496 | 192 / 110 |
| unpredictable_cfg | 0.604 | 1.007 | 0.525 | 0.525 | loss | 474 / 536 | 218 / 132 |

The loop result improves substantially over R295, and xorshift is now close
to the measured GCC reference. That does not satisfy the requested target:
loop algebra, idempotence and rotate recognition remain clear weaknesses.
Pressure and several other cases are unresolved within the chosen band.
R296 is smaller as an ELF in many cases but **not every case**, and its
actual text is often larger than GCC's. Whole ELF size includes headers,
layout and data; GCC .text excludes any separate read-only constant pool.
There is no machine-code-density victory claim based on header padding.

The main four-fixture benchmark is also retained, with 40 interleaved samples,
stack-only and mature native routes, and instrumented backend memory. It has
a different default GCC linker layout; the compact GCC scorecard above is
the primary competitor result. The zero-register mode is a semantic
reference and is not performance-competitive on every fixture.

## Compilation, memory and footprint

Across the finite scorecard, native R296 full-command compilation medians
range from **0.761–0.839 ms**, versus **19.798–27.389 ms** for the
matched GCC -O2/-O3 commands. These are measured supported programs, not
feature-equivalent full toolchains, and cold-cache behavior was not measured.

The instrumented four-fixture backend snapshots record **508–532 KiB peak
RSS** and **47,876 KiB virtual space** for optimized codegen, excluding the
CLI. GCC scorecard peaks are **14,080–15,744 KiB** for the largest process in its
compiler subprocess tree, measured via a small native fork/wait4 reference
helper. That is not simultaneous total tree RAM. The two memory scopes are
stated explicitly; complete comparable memory accounting remains unmeasured.

The shipped CLI is **46,176 bytes**, native backend **160,464 bytes**;
the selected seven executables sum to **271,680 bytes**. The complete kit also
contains libraries, sources, tests and retained release generations. The
archive's final size and integrity inventory are in its separate audit.

## Executed semantic verification

| Evidence | Result |
|---|---|
| New integer/immediate/comparison/shift fixtures | **772** |
| New fixture execution comparisons against actual retained R295 | **1544** |
| Independent allocation reports for those fixtures | **1544** |
| Independent class/liveness/interference assertions for those fixtures | **618,264** |
| Retained pressure/cyclic-PHI/mutation allocation reports | **446** |
| Retained allocation proof assertions under version 2 | **324,517** |
| R294 semantic/SSA/capacity/mutation suite | 48,277 assertions; passed |
| Anonymous publication, abort, umask and 24-writer race | Passed |
| R293 integration/safety + stable build byte parity | 545 + 610 assertions passed |
| Historical R242–R271 compiler scripts | 35/35 passed |
| Prior source/Machine, paired-return, wide ABI, ownership, FP and SysV/DWARF suites | Passed |

Tests independently derive full-width results, pure constants, branch-only
predicate eligibility, aliases, CFG liveness and interference. They verify
reused spill-slot lifetimes and compare native execution with stack-only,
retained R294/R295 binaries and mature wide-native where applicable.
Assertions/reports include repeated checks, not that many independent
source programs. Accepted mutated CFGs are verified structurally but not
executed because they may not terminate. Semantic success does not pass
the competitor performance gate.

## Explicit remaining work

1. **Loop analysis and recurrence/idempotence simplification.** GCC can
   eliminate work that Kru still iterates. This is visible in the published
   affine and AND/OR cases, rather than hidden by favorable microbenchmarks.
2. **Rotation/bit idioms, coalescing and cost-based loop optimization.** These
   gaps affect both runtime and instruction density. Unrolling/SIMD need
   measured wins and correct CPU/OS feature handling with portable fallbacks.
3. **Clang and full supported-category coverage.** No executable Clang driver
   was available here. Mature floating-point, memory/ownership, numerical
   libraries and other full-language workloads are not covered by this
   16-case scalar scorecard. GCC RAM, binary and runtime results do not imply
   wins in those unmeasured areas. Other CPU generations remain untested.
4. **Full v1 architecture.** The path remains one zero-argument integer
   function, at most 1,024 records, 256 source vregs and 256 blocks. Calls,
   recursion, ownership/aggregate/FFI, call-aware GPR/XMM allocation,
   float/fenv/debug parity, native self-hosting and QEMU validation remain
   open. Keep the mature backend until replacement parity is demonstrated.
5. **Existing frontend inference gap.** An untyped literal-left unsigned
   comparison such as `0 < x_u32` is rejected by both retained R295 and
   R296. An explicitly typed constant works. The new tests use typed
   operands to exercise the selector; they do not claim this parser/type
   inference defect is fixed.

## Reproduction

```sh
sh tools/development/rebuild_r296.sh
./kru cfg-native input.kru output.elf
./kru cfg-native input.kru stack-reference.elf --stack-only
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg  # KREG295! version 2
sh tools/development/run_r296_checks.sh --full
python3 benchmarks/r296/scorecard.py
python3 benchmarks/r296/compare.py
python3 tools/development/verify_tree.py
```

The scorecard records `everything_gate: BLOCKED`; compiler regressions are
separate. Rerunning benchmarks changes their JSON files, so reseal local
manifests afterward. ZIP extraction must preserve Unix symlinks/modes.
Anonymous publication needs O_TMPFILE support and fails closed; procfs is
needed for its unprivileged linking fallback. Atomic visibility is not a
power-loss durability promise. Integrity manifests are unsigned consistency
checks; the separate archive SHA identifies the delivered bytes.
