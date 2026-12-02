# Kru R245 Engineering Report — 32-bit Native IR Structural Inspection

**Date:** 16 November 2026  
**Base:** Kru R244 working kit  
**Platform:** Linux x86-64 / freestanding GNU assembly, syscall-only production compiler  
**Release status:** verified incremental IR infrastructure. **Not full wide codegen or Kru 1.0.**

## Summary

The `KRMIR242` transport already stores a 32-bit record count and 32-bit per-record operand fields. R244's only importer, however, always narrowed the values to 16-bit legacy fields before any of the compiler's substantive verification. That importer continues to reject packets exceeding 65,535 total records, 32,767 per function, or 65,535 register IDs. R245 provides an independent native **structural inspection** pass that can traverse the larger transport *without truncating any field*. It is available as a direct native flag or a pin-checked public CLI command:

```sh
./kru inspect-ir32 input.krir32
# Or directly:
./kru-wide180 input.krir32 /dev/null --inspect-ir32
```

The optional output argument for the direct compiler is ignored: inspection never creates or writes the destination. An input that is not IR32 fails immediately. The existing `wide-build` and IR32->legacy lowering paths retain their old fail-closed limits; no unsupported 32-bit value is silently compiled.

### What the native inspector checks

- Exact `KRMIR242` and `KRMTYP42` magic, matching u32 header counts, safe packet-length arithmetic and full input bounds before variable-length reads.
- Contiguous nonempty 32-bit function record ranges, ordered from record zero, exactly covering the record count; reserved-zero and entrypoint argument-count checks.
- Every 20-byte record's reserved bits, lexical-depth range, and each function's required final RET opcode; reads all three 32-bit operand fields without narrowing.
- Each typed function trailer's return tag, sixteen parameter tags, 32-bit register-tag array length and tag range (0–10), zero sentinel, and exact optional string-trailer length under the configured string budget.
- Reports total functions, total records, largest declared register-tag array, and largest 32-bit operand field, without performing an ELF write.

**Scope caveat:** Structural correctness does not establish semantic correctness. For example, the pass does **not** prove that a particular operand is assigned, that a branch targets a valid block, or that each opcode uses values of compatible types. Some structurally valid packets are not valid executable programs. This is intentionally distinct from the legacy semantic/type/SSA verifiers.

### Code changes

| File | Change |
|---|---|
| `compiler/machine/wide245_ir32_inspect.S` | New native structural inspector, no conversion/narrowing or heap allocations |
| `compiler/machine/wide179.S` | `--inspect-ir32` option and safe dispatch before legacy IR32 importer |
| `compiler/native_driver/commands165.S` | `kru inspect-ir32 PACKET` public command through SHA-pinned backend |
| `compiler/native_driver/driver75.S` | CLI version metadata |
| `tools/development/rebuild_r245.sh` | Rebuild and re-pin the native release with existing explicit resource profiles |
| `tests/r245/test_native_ir32_inspect.py` | Wide stress inputs, malformed inputs, randomized mutations, no-output checks |
| `benchmarks/r245/measure.py` | Paired R244/R245 compilation and large-packet inspection timing harness |

Production compiler and CLI remain entirely freestanding x86-64 assembly. Python is used only for development tests/benchmarks and release packaging.

## Verified tests

| Gate | Result |
|---|---|
| Synthetic 70,001/100,001/150,000 total-record IR32 packets | Structurally inspected successfully (not lowered) |
| Up to 220,000 typed virtual-register metadata entries | Inspected without narrowing |
| 90,000 operand field | Read and reported as a u32 |
| Targeted malformed packets | 23 rejected cleanly |
| Deterministic bit mutations of a large packet | 128 handled without crashes, hangs, or output publication; some remain structurally valid |
| Unsupported wide packets through normal codegen | Still rejected without publishing an ELF |
| R244 large-CFG regression | 43 groups passed |
| R244 allocator compatibility | 16 byte parity + 16 runtime parity comparisons passed |
| R243 large-native regression | 19 matrix groups passed |
| R242 IR32 round-trip and malformed-input suite | Passed |
| R237 triple-expression SIMD | 25,557 optimized/scalar executions passed |
| R237 two-load SIMD | 2,652 executions passed |
| R236 single-node byte SIMD | 7,892 executions passed |
| R236 two-node byte SIMD | 7,728 executions passed |
| Machine CFG oracle | 2,500 programs matched |
| Buffer/memory ownership oracle | 2,800 executions matched |
| SysV floating ABI regression | 64 checks passed |
| Native revocable-buffer ownership | 192 checks passed |
| SSA memory and source/resource scaling | Inherited suites passed |

### Measured timing

Medians from 50 interleaved samples for paired compile tests (R244 reference and R245 on the same host), including process startup and writing output. Timing differences overlap with ordinary host noise.

| Workload | R244 | R245 |
|---|---:|---:|
| Tiny source | 0.559 ms | 0.565 ms |
| 6,000-assignment helper | 12.191 ms | 12.343 ms |

A synthetic 150,000-record packet containing 220,000 declared virtual-register type entries was inspected in **1.750 ms median** over 50 runs. That is **structural inspection**, not IR verification, optimization, code generation, or native execution.

The compiler remains **103,120 bytes** and the public CLI **44,632 bytes** on disk in the default build. These binary sizes do not measure `.bss` reservations or process RSS. The inspector itself needs only constant auxiliary state and the already loaded input packet; the compiler's configured input budget still determines the maximum packet size accepted.

## Remaining blockers

The native code generator has not been widened to a 32-bit record layout. Large executable functions require a versioned 32-bit in-memory Machine record representation and migration of all consuming code together: CFG/PHI, dominance and SSA maps, register definition tracking, register allocation, stack-slot assignment, relocations, ELF encoder, debug emission, and dynamic memory budgets. Those are not implemented here. General vectorization, FMV, ARM64/GPU, and self-hosting also remain outside this release.

The key win in R245 is a **safe, low-cost, genuinely wide IR input boundary** that can now be independently stress-tested, without claiming code generation functionality it doesn't have.
