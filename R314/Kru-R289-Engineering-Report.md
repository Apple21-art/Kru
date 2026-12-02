# Kru R289 — Source-derived CFG lowering and compact native ELF

**Status:** implemented and tested experimental native compiler path. **Kru v1 is not complete.** The installed, mature production compiler and its default `kru build` behavior are unchanged.

## Changes to actual source and code generation

### 1. Native source-CFG lowering

`tools/experimental/r289/ir32_machine289.S` is a syscall-only x86-64 assembly executable, developed from the fully verified R288 source-to-IR32 bridge. It reads typed `KRMIR242`/`KRMTYP42` packets emitted by the actual Kru frontend. In addition to the retained straight-line `i64`/`u64` support, it now recognizes **one bounded, structured forward source branch** and lowers its predecessor-specific SSA definitions into `KCFG284!` v2.

It recognizes two exact shapes:

- A single signed-`i64` comparison (`LT64`, IR32 opcode 24, producing a typed i32 boolean), `BRZ`, a true arm, forward `BR`, a false arm, and a shared final `RET`.
- The same typed `BRZ` with a true arm and no `else`, where the false edge proceeds directly to the common final `RET`.

Each arm has its own mapped SSA values. The translator snapshots the entry register map, restores it when entering the false arm, and assigns unique 32-bit identities for every arm-local source-register definition. The true and false final source identities become two predecessor-specific PHI copy inputs. Their machine operations are serialized into the existing R284 typed Machine packet, then passed through the R282 PHI copy machinery in the native Machine emitter.

**Important boundary:** with a zero-argument, pure `main`, the entry-block condition is derived from compile-time-available constants. The translator evaluates the pure entry arithmetic and the signed comparison into verified initialized scalar slots. The generated ELF still takes the corresponding machine-code branch and executes only the selected arm. This is **not** support for general runtime-dependent conditions, multi-block loops, nested/serial branches, calls, I/O or memory effects. Unsupported shapes fail with exit 64 and zero output. The constrained entry evaluation does not represent a general source SSA, optimizer or dynamic branch condition lowering.

IR32 is fully scanned and type-checked before writing any `KCFG284!` bytes. The translator also checks both branch targets, exact unique forward-jump structure, final shared return, 32-bit indices, value provenance, per-arm definition order, type tags, typed boolean canonicality, slot/operation budgets, and packet framing. It supports at most one source branch, 512 source records, 1,024 vregs/SSA slots, and 256 machine arithmetic records. It rejects unsupported operators and effects rather than silently using a different backend.

### 2. Compact ELF machine-code emission

`tools/experimental/r289/ssa_machine289.S` retains the R287 native scalar allocator, next-use RHS caching, dead-code elimination, typed Machine SSA verification, physical GPR/XMM codegen, and PHI block linker. It changes one **independent footprint parameter**: the x86-64 ELF entry/code offset moves from 4,096 to 256 bytes, after the 176-byte ELF and program-header region. The input remains the exact `KCFG284!` v2 wire protocol.

Across the 120 GPR/XMM regression programs, the emitted code and data at the new offset match R287's bytes after its old offset *exactly*; generated execution results match independent numeric oracles. This reduces each emitted ELF by **3,840 bytes** without changing the instruction stream. The ELF load segment remains RX and the stack is marked RW/non-executable. No speedup or reduction in actual executed instruction count is claimed from moving the file offset.

### 3. Release and rollback safety

`tools/experimental/r289/rebuild.sh` holds the existing `.kru-build.lock`, assembles both candidate tools in an isolated temporary directory, and executes real-source true/false ELF smoke tests before publishing the experimental tool binaries. Competing writers fail with exit 75. Each binary is installed by same-filesystem atomic rename; the two renames are **not** a cross-tool atomic generation switch, but both tools retain KCFG v2 compatibility. The selected production generation and its backend SHA-256 pin are never changed.

`build_source.sh` compiles real Kru source using the installed frontend, R289 translator and compact native emitter. It stages output in the destination filesystem and publishes with a hard link, refusing to overwrite an existing executable. A failed translation cannot publish a partial ELF. Offline tests also inject assembler failures and lock contention to ensure the previous binaries remain unchanged.

Python is an offline regression/benchmark oracle only. Compiler translation, assembly Machine emission and output execution require no Python, C, LLVM, JIT, GC or VM.

## Reproduce

```sh
sh tools/experimental/r289/run_regressions.sh
sh tools/experimental/r289/build_source.sh tests/r289/branch_true.kru /tmp/kru289.elf
/tmp/kru289.elf | od -An -tu8
python3 tools/development/verify_tree.py
```

The first example prints raw little-endian u64 `7`. Unlike the mature backend, this development ELF prints eight bytes and exits 0, instead of returning the program's value as its process exit status. The differential tests account for that deliberate convention.

## Verification scope

- R289 source-derived branch/straight-line differential: **2,085 assertions**, including 120 randomized real Kru branch programs, 300 mutated IR32 inputs, signed negative conditions and independent result calculations.
- Compact Machine-emitter differential: **604 assertions**, including 120 typed GPR/XMM Machine programs, the full 256-operation pressure range, and exact machine payload comparison with R287.
- Retained R288 source bridge: **2,477 assertions** and 140 randomized real Kru programs.
- Retained R284–R287 Machine-emitter test suites: **8,600 assertions**.
- R289 release safety: **10 checks**, including refusal to overwrite output, malformed source rejection, shared writer-lock contention, failed assembler rollback, and unchanged mature compiler hashes.

The 35 historical production regression scripts are **not rerun in this development release**. The retained production executables are compared by SHA-256 against the input R288 kit and are unchanged. The full source-to-native path remains experimental.

## Local benchmarks

See `Kru-R289-Benchmark-Results.json`. On the local test system, the compiled true-branch fixture was 493 bytes with the mature backend, 4,399 bytes with the R287-layout experimental emitter and 559 bytes with R289's compact layout. Source and output conventions differ. Runtime performance, whole-program compilation throughput and working-set memory are not established by these measurements.

The R289 source converter has approximately 230,528 B of static BSS, consisting primarily of bounded IR, typed SSA, packet serialization and source mapping arrays. This is virtual/static storage, not a measured resident peak. Assembler and linker are used only to build the native developer tools.

## Still outstanding for Kru v1

The bridge still cannot lower arbitrary source basic blocks, general PHIs or backedges, nonconstant branch predicates, SSA effects/calls, full aggregate/FFI ABI, call-aware GPR/XMM live ranges and spilling, complete FP semantics, ownership/reclamation, DWARF, CPU-adaptive multiversioning, the complete auto-vectorizer/unroller, QEMU cross-generation execution or full native self-bootstrap. Proper handling of errors/traps/volatile operations is also not part of this pure scalar subset.

**Do not remove the mature backend, flip the production `build` default, or claim finished v1 until complete source-to-Machine parity and all retirement gates pass.**
