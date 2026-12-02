# Kru R294 — native scalar CFG SSA and atomic publication

**Verified implementation milestone. Kru v1 is incomplete; legacy retirement remains blocked.**

R293 exposed a working native compatibility route but did not lower general
control flow through the replacement SSA emitter. R294 adds a separate,
strict native command that does: `kru cfg-native`. It reuses Kru's established
source parser, constructs its own typed SSA, then emits x86-64 from those
SSA identities. No old emitter is called when this command rejects input.

## Implemented in first-party assembly

- General scalar basic-block discovery, reachable CFG analysis and backwards
  liveness, without a one-branch or one-loop shape recognizer.
- Distinct SSA definitions and live-in PHIs, including loop backedges;
  checked incoming values and types on every reachable predecessor edge.
- Direct SSA-to-x86-64 emission for nested branches/loops, early returns,
  critical edges and irreducible control flow within the supported profile.
- Copy coalescing, trivial-PHI elimination and compact stack homes. Each
  retained PHI edge snapshots every source before writing destinations,
  preserving swaps and longer parallel-copy cycles.
- i32/u32/i64/u64 wrapping arithmetic, bitwise operations, width-checked
  shifts (trap 101 on invalid counts), comparisons, getc/putc effects and
  normal Linux process return status.
- Nonexecutable canonical SSA graph export through `kru emit-cfg-ssa`.
  Its source identities, type table and PHI edge inputs can be audited
  independently of the code emitter.
- Anonymous-file atomic publication for the new commands: full writes and
  final permissions precede a no-overwrite `linkat` commit. Existing files,
  directories and dangling symlinks survive failures and racing publishers.
- A pinned, reproducibly assembled R294 native CLI/backend generation with
  stop-ship SSA export and nested-loop execution checks before selection.

Default `kru build` behavior remains compatible. The retained R293 unified
fallback and all mature backend families remain available. This new path
uses stack homes for representative values; it is **not** a general GPR/XMM
register allocator or full-language ownership/ABI implementation.

## Executed verification

| Evidence | Observed result |
|---|---|
| New source cases | 191 |
| Hand-authored CFG cases | 2 (PHI swap and irreducible region) |
| New source/raw execution comparisons | 400 native executions |
| Independent SSA dominance/PHI graph checks | 207 graphs |
| New semantic/graph/capacity/mutation assertions | 48,277 |
| Mutated IR32 packets | 1,400: 1,386 rejected, 14 structurally accepted and independently graph-checked |
| Resource limits | Accepted exact record/vreg/block limits; rejected first over-limit values |
| Publication race | 24 writers; exactly one published the complete expected ELF |
| Forced abort | Native test-only SIGSTOP immediately before commit, then SIGKILL: no target file |
| Alternative anonymous-inode linking | Forced procfd route executed and matched expected ELF bytes |
| R293 integration and safety | 545 assertions passed |
| Stable `build` byte parity | 610 assertions passed |
| Historical R242–R271 compiler suites | 35/35 passed |
| Retained R292/R291/R290/R289/R288, pair-return, 64-bit ABI and SysV/DWARF suites | Passed |

Counts include assertions and structural checks, not that many independent
source programs. The independent checker computes dominators by a different
algorithm and verifies ordinary and predecessor-edge PHI uses. Its SSA
interpreter checks each executed source/raw fixture against the manual or
Python expected result before the generated program is compared. Mutated
accepted packets are not executed because an arbitrary CFG may not terminate.

Publication checks also cover preserved sentinels, pre-existing and dangling
symlinks, directories, umask 077, incompatible option rejection and the
absence of named temporary output artifacts. Fault-injection symbols are
assembler-only test settings and are absent from the production image.

## Same-workload compiler and runtime measurements

Warm wall-clock medians from **40 samples per measurement**, on an AMD EPYC
9V74 host. Compile times include the native CLI, pin verification, backend
startup and publication; they exclude source-file creation and rebuilding
the compiler itself. Runtime includes executable startup. Loop and xorshift
cases each run 500,000 iterations with identical runtime input across all
three implementations.

GCC is an external freestanding C `-O2` reference using inline Linux syscalls,
without libc, LLVM or `-march=native`. All three outputs agree on exit status
and stdout for each benchmark. ELF sizes include each toolchain's own ELF
layout, so the GCC file-size gap is not a code-quality conclusion.

| Workload | Route | Compile median ms | Runtime median ms | ELF bytes | Backend peak RSS KiB |
|---|---|---:|---:|---:|---:|
| branch | r294_cfg | 0.686 | 0.295 | 594 | 440 |
| branch | mature_wide | 0.670 | 0.255 | 591 | 372 |
| branch | gcc_O2 | 20.274 | 0.221 | 8728 | not measured |
| loop | r294_cfg | 0.637 | 2.468 | 850 | 452 |
| loop | mature_wide | 0.552 | 1.831 | 677 | 372 |
| loop | gcc_O2 | 21.284 | 0.774 | 8728 | not measured |
| xorshift | r294_cfg | 0.618 | 2.798 | 1000 | 448 |
| xorshift | mature_wide | 0.587 | 4.212 | 897 | 376 |
| xorshift | gcc_O2 | 21.530 | 1.186 | 8728 | not measured |

The new SSA path wins the tested xorshift comparison against mature wide
codegen but loses the branch-heavy loop comparison. GCC remains faster on
both hot loops. These results do not establish general compiler or library
superiority. Exact P95s and host/tool versions are in
`R294-Benchmark-Results.json`; workload sources and reproduction commands
are in `benchmarks/r294/compare.py`.

Memory figures come from `/proc/PID/status` on same-resource-profile native
backends stopped at a test-only publication barrier, excluding the CLI.
The measured R294 backend peaks are **440–452 KiB RSS**, with **42,704 KiB
virtual address space** in those samples. The small instrumentation changes
layout slightly; this is not a cross-platform memory guarantee. Earlier
wait4 samples were discarded because inherited Python high-water marks
contaminated them. GCC RSS was not measured. R294 benchmark program stack
frames are **176 / 304 / 384 bytes** for branch / loop / xorshift.

The shipped CLI is 46,176 bytes; the backend is 152,272 bytes. The final audit contains authoritative hashes
and sizes. Static compiler BSS reserves virtual pages lazily and must not
be confused with resident RAM.

## Supported profile and explicit limits

One function, zero parameters, integer scalars only; at most **1,024 IR
records, 256 virtual registers and 256 basic blocks**. Forward/backward
edges and arbitrary reachable joins are supported within these bounds;
the entry block cannot have incoming edges. All record shapes/types are
validated, including unreachable blocks. The canonical SSA format and
supported opcode families are documented in `compiler/machine/WIDE294.md`.

Calls/recursion, multiple functions, parameters, owned buffers, aggregates,
FFI, f64/fenv, debug/unwind, general syscalls, CPU dispatch/SIMD and native
bootstrap are unsupported in this new path and fail closed. Mature native
routes continue to provide their independently verified existing features.
`O_TMPFILE` requires kernel/filesystem support; unsupported filesystems fail
without publishing an output. The procfd publication fallback requires procfs
when unprivileged `AT_EMPTY_PATH` is unavailable. Atomic visibility and
no-overwrite do not imply power-loss durability.

## Competitor references and acceptance policy

| Reference | Applied or retained criterion |
|---|---|
| GCC `-O2` | Executed same-workload external reference; publish losses and startup/size context alongside wins |
| QBE | Compact SSA design reference; correctness of SSA/PHI inputs is an explicit contract, not implied by a successful compile |
| GMP | CPU-specific assembly, runtime fat-binary selection and measured tuning are relevant to future math-library/dispatch work |
| Goose | Explicit scalar-width semantics and executable documentation examples are useful parity criteria |

No competitor implementation code was copied or linked into Kru. No GMP,
QBE or Goose performance benchmark was run in this release; they are design
references, not claimed wins. This change does not improve Kru's big-integer
or numerical libraries. Future GMP/BLAS/FFT comparisons need matching operand
sizes, semantics, CPU features, correctness oracles and crossover results.

Primary references consulted:

- QBE: https://c9x.me/compile/ and https://c9x.me/compile/doc/il.html
- GMP CPU selection/fat binaries: https://gmplib.org/manual/Build-Options
- GMP tuning: https://gmplib.org/manual/Performance-optimization
- Goose scalar semantics and checked examples: https://aardappel.github.io/goose/docs/reference.html
- Linux anonymous output/linking: https://man7.org/linux/man-pages/man2/open.2.html and https://man7.org/linux/man-pages/man2/linkat.2.html

## Remaining v1 gates

This closes the single-function general scalar CFG/SSA-emission gap within
the declared profile. Full-language HIR/SSA, multi-function calls/recursion,
call-aware physical register allocation and spilling, ownership/aggregate/
FFI parity, floating-point/debug parity, CPU-adaptive optimization, QEMU
cross-generation validation and fully native self-hosting remain open.
QEMU was unavailable and no cross-generation execution claim is made.
**Keep the mature backend until these gates are independently satisfied.**

## Reproduction

```sh
sh tools/development/rebuild_r294.sh
./kru cfg-native tests/r294/cfg_loop.kru /tmp/r294-cfg.elf
/tmp/r294-cfg.elf  # expected exit 10, empty stdout
./kru emit-cfg-ssa tests/r294/cfg_loop.kru /tmp/r294-cfg.kssa
sh tools/development/run_r294_checks.sh --full
python3 benchmarks/r294/compare.py
python3 tools/development/verify_tree.py
```

Benchmarks regenerate their results file, so reseal the local integrity
manifest afterward if modifying the kit. Integrity manifests are unsigned
consistency checks, not cryptographic proof of provenance. The final archive
SHA and separate clean-extraction audit identify the delivered bytes.
