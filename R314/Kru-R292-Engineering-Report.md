# Kru R292 — Multi-feature integration and normal-exit Machine ABI

**Release class:** opt-in integrated development kit. **Not Kru v1; not authorization to retire either mature compilation path.**

## Why the architecture work changed direction

R288–R291 proved only small source-derived sublanguages in the replacement Machine path. Meanwhile, the mature native compiler is split across two real entrypoints with different supported language operations. The new work is therefore **two actual changes together**: (1) repair observable process-return ABI behavior in a native SSA Machine emitter, and (2) create an audited integrated compiler route and cross-feature correctness gate that exposes *all* the missing families in one place. It avoids pretending that a standalone opcode addition finishes a feature.

## Implemented changes

1. **Native x86-64 Machine ELF return ABI.** `tools/experimental/r292/ssa_machine292.S` emits a Linux `exit` using the verified successor PHI output slot instead of an unconditional `write(1, &value, 8)` and zero exit code. The new path preserves stdout, propagates low-eight-bit process exit status as normal Linux/Kru `main` semantics, and shrinks the dual-input ELF from 698 to **678 bytes**. This is machine-code generation, implemented in freestanding GNU x86-64 assembly, not a Python/C/LLVM runtime. It keeps typed SSA use-def, full R291 input packet validation, GPR/XMM RHS caching, PHI blocks, branch relocation and no-exec stack.
2. **Immutable, pinned native generation.** `tools/experimental/r292/rebuild.sh` builds the bridge and new emitter together under the shared kernel writer lock, executes true/false/EOF stop-ship semantic tests, checks the bridge against the exact prior R291 image, and switches one generation pointer. Existing production binaries and R291 experimental generations are untouched. The strict `build_source.sh` publishes only verified nonempty ELFs and refuses overwrite. Unsupported source stops without an executable.
3. **Explicit full-language compatibility route.** `tools/experimental/r292/unified_build.sh` is a *temporary development orchestrator*, NOT a new full compiler. In `--auto`, it first uses the mature `kru build`, then visibly attempts `kru wide-native` if the former rejects an input. It prints which real native backend compiled the result. `--require-default`, `--require-wide`, and `--require-machine` refuse fallback. Output publication uses no-overwrite hard links; failures leave no target ELF. No production `kru build` interface was modified.
4. **Cross-feature v1 regression gate.** `tests/r292/test_full_feature_gate.py` tests independent expected results across scalar arithmetic, source runtime inputs, loop PHIs, recursive paired returns, ownership transfer, nested owner CFGs, 64-bit/f64 aggregate return ABI, Linux syscalls, CPU integer primitives, observable side-effect order, and invalid programs. The package also includes the 12-source/6-comparator runtime ABI matrix, compatibility router safety tests, mutation corpus, and publication/locking tests. It generates a JSON blocker list that correctly keeps legacy retirement **BLOCKED**.

## Confirmed cross-backend support gaps

| Feature tested | `kru build` / `wide-build` | `wide-native` / relevant SSA32 |
|---|---|---|
| Owned buffer returns / nested owned CFG | Correct executable | `wide-native` rejects |
| `sqrt64` and the tested floating-point intrinsic suite | Correct executable | `wide-native` rejects |
| Pair-return calls in a loop | `build` rejects a valid program | `wide-native` and `ssa-pair-native` execute correctly |
| Two ordered runtime `getc()` values | Correct executable | `wide-native` and bounded experimental Machine path execute correctly |

These are measured interface gaps, not evidence that any backend is generally unsound or that a failing input is always a parser bug. The modes use different source/IR capabilities. The opt-in router makes the selection visible rather than silently calling the split a single unified native compiler.

## Executed regression evidence

| Suite | Outcome |
|---|---:|
| R292 cross-feature / known-gap / negative tests | 226 assertions, 56 compiles and executions, 7 expected rejections |
| R292 runtime input/operator process ABI | 314 assertions; 12 source forms, 6 signed comparisons, both operand orders |
| R292 unified compatibility dispatcher | 42 assertions |
| R292 mutated IR32 / KCFG packets | 3,200 tested: 3,082 rejected, 118 structurally accepted, no observed crashes |
| R292 publication, pin, rollback and locking | 11 checks |
| Inherited R291 experimental end-to-end suites | 11,237 checks/assertions passed |
| R271 source pair returns | 2,255 checks passed |
| R276 cyclic SSA/PHI | 1,296 checks passed |
| R281 high-width call/return semantics | 2,781 checks passed |
| R205 16-argument SysV/GPR/XMM stack ABI and DWARF parameters | 64 checks passed |
| R206 lexical DWARF/unwind/ABI | 26 checks passed |

Counts include structural rejections and test assertions, not 21,452 different source programs. The full 35-script historical production sweep was **not** rerun for R292; production bytes are unchanged and high-value specialized suites above were rerun.

## Output and compiler performance snapshot

On the dual-`getc` source, under **40 full-command warm invocations** on the local Linux host, including all process startup and shell overhead where applicable:

| Compilation route | Median, ms | P95, ms | ELF bytes | One-run process-tree peak RSS, KiB |
|---|---:|---:|---:|---:|
| `kru build` | 3.119 | 9.858 | 482 | 768 |
| `kru wide-native` | 1.080 | 3.759 | 591 | 256 |
| R291 experimental source path | 20.745 | 31.874 | 698 | 1024 |
| **R292 normal-exit Machine path** | **24.074** | **53.958** | **678** | **1024** |
| R292 opt-in unified auto route | 18.098 | 23.582 | 482 | 768 |

These numbers are full-command measurements, not isolated generated-code runtime throughput. Peaks are one `/usr/bin/time` sample; tiny figures are noisy and environment-sensitive. R292 is **not faster** than the mature compiler in this test. The size improvement is caused by removing the eight-byte-output syscall sequence, not by a general register allocation breakthrough.

## Outstanding full-feature requirements — STOP-SHIP gates

- Canonical, full-language typed HIR/SSA32 with arbitrary CFG shapes, multi-result definitions, loops, effect ordering, and independent proof of PHIs.
- Direct source-to-Machine lowering for multiple functions, recursion, arbitrary runtime branches and loops; bounded two-predecessor Machine packets are not enough.
- Lifetime/interference-aware whole-function GPR/XMM allocator, call-clobber and callee-saved preservation, ABI-correct spills/coalescing.
- Ownership, reclamation, aggregates and all FFI SysV ABI variants in the replacement backend.
- Full IEEE/fenv semantics and equivalent DWARF/debug/unwind information in replacement-generated programs.
- Auto-vectorization, unrolling, CPUID+OS-supported CPU multiversioning (not SSE2-only), cost-model wins across AMD/Intel generations, and cross-generation/QEMU execution.
- Complete native bootstrap, verified deterministic reproducibility, source parity, compatibility and benchmark acceptance before retirement. The legacy backend **must not be removed** yet.

## How to use and reproduce

```sh
# Rebuild the native R292 pair without altering the installed compiler:
sh tools/experimental/r292/rebuild.sh

# Direct strict Machine path, process exit status matches normal Kru:
sh tools/experimental/r292/build_source.sh tests/r291/dual_compare.kru /tmp/r292-example.elf
printf '\003\002' | /tmp/r292-example.elf
echo $?  # 7

# Full language, explicit mature native compatibility routing:
sh tools/experimental/r292/unified_build.sh tests/r215/basic.kru /tmp/r292-owner.elf --auto
# Prints selected backend on stderr; --require-machine forbids fallback.

# Complete focused v1 integration and retained semantic gates:
sh tools/experimental/r292/run_regressions.sh
python3 tools/development/verify_tree.py
```

All SHA-256 file hashes and native references are locally consistency-checked, but the archive manifest is **unsigned**, not proof of supply-chain provenance or crash-power-loss durability. R292 does not replace the selected native compiler or any published R291 generation.
