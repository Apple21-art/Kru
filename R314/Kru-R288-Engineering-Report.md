# Kru R288 — Native Source-IR32 to Machine-SSA Bridge

**Status:** completed, bounded experimental source-derived Machine lowering; **not** Kru v1 and **not** a production backend replacement.

## What actually changed

R284–R287 execute the `KCFG284!` Machine-SSA packet, but the scalar operations were authored by fixtures. R288 introduces `tools/experimental/r288/ir32_machine288.S`, a new **freestanding GNU x86-64 assembly tool** that reads the `KRMIR242` + `KRMTYP42` transport produced by the actual native `kru emit-ir32` frontend and translates a strictly supported single-function subset to the same Machine packet.

The translation creates a fresh, monotonically increasing SSA identity **for every definition**, so overwrites of an IR32 mutable virtual register become independent definitions with correctly resolved source identities. Constants are preinitialized and pure arithmetic/copy operations are emitted into the true predecessor of an explicit synthetic two-edge CFG. It generates canonical `KMCF282!` edge-copy fragments, a shared successor, scratch layout and an always-true condition. The existing **native R287 Machine emitter** receives the resulting packet and emits the new standalone ELF.

The translator verifies the full record stream and typed trailer *before any stdout bytes are written*. Unsupported source features or malformed byte packets fail with exit 64 and empty output. The script `build_source.sh` only publishes a complete generated ELF using a same-filesystem hard link; it never overwrites an existing destination.

**Compiler runtime:** native Kru frontend + native R288 converter + native R287 emitter, with an optional POSIX-shell orchestration wrapper. No Python, C, LLVM, dynamic compiler runtime, JIT or GC. Python is used only for offline test and benchmark scripts.

## Accepted scope and exact bounds

- A single `main` function, **zero parameters**, straight-line records and no effects.
- All register types and return type are `i64` (tag 2) or `u64` (tag 3), uniformly one type per function.
- Supported IR32 record opcodes: `CONST32` (1), `MOV` (11), `ADD` (2), `SUB` (3), `MUL` (4), `AND64` (26), `XOR64` (27), `OR64` (28), `SHL64` (29) **only with a proven constant count 0..63**, and final `RET` (6).
- `SHL64` is lowered to an `i64/u64` multiplication by `2^count` modulo 2^64, preserving exact raw 64-bit bit patterns. This also supports large 64-bit integer literals emitted by Kru's existing constant-building strategy.
- At most 512 IR32 records, 1024 source virtual registers, 256 arithmetic/copy Machine operations and 1024 uniquely typed SSA/spill slots including R282 scratch.
- No branches, real source PHIs, loops, nonconstant shifts, multi-function calls, f64, i32 wrapping, ownership, aggregates, traps, exception/unwind, FFI or debug generation. Unsupported features **reject** instead of silently routing through IR32 code generation.

The generated CFG is **synthetic**. The true arm executes the source-derived block and its PHI moves; the false arm is only a safety/control-flow execution oracle and returns zero. This release does not claim full source-to-SSA CFG recovery or general live-range allocation. It **does** replace the formerly hand-supplied scalar operation lists with source-derived, type-checked definitions for the supported path.

## Source-to-native workflow

```sh
# Rebuild the independent 100% assembly native bridge
sh tools/experimental/r288/rebuild.sh

# New fail-closed convenience entry point: refuses to overwrite output
sh tools/experimental/r288/build_source.sh \
  tests/r288/fixtures/simple64.kru /tmp/r288-simple.elf

# The executable prints an 8-byte little-endian integer, rather than
# exiting with its result as the legacy compiler does.
/tmp/r288-simple.elf | od -An -tu8

# Direct native pipeline, for inspecting the source-derived Machine packet:
./kru emit-ir32 tests/r288/fixtures/simple64.kru /tmp/r288.ir32
./tools/experimental/r288/kru-ir32-machine-r288 < /tmp/r288.ir32 > /tmp/r288.kcfg
./tools/experimental/r287/kru-ssa-machine-r287 < /tmp/r288.kcfg > /tmp/r288.elf
```

## Tests and evidence

`tests/r288/test_source_machine.py` creates randomized real Kru source programs, calls the original frontend, feeds the **real binary IR32** through the native translator and existing Machine emitter, executes the ELF and verifies all eight result bytes against an independent Python modulo-64-bit oracle. For each case, the mature compiler is also built/executed and its exit status checked. The suite additionally switches the synthetic condition to test the false edge, checks compiler-result determinism, validates large 64-bit literals, negative/overflow arithmetic and source-register reassignment, and mutates malformed binary packets. It requires failures to return 64 with **zero emitted bytes**.

The R288-specific suite was run successfully with **2,477 assertions**, including 140 randomized full-source programs and 500 random byte-mutated IR32 packets. The retained R287 Machine regressions are tracked separately. None of these limited tests establish coverage for unimplemented source features.

### Performance and size, local subprocess benchmark

| Fixture | Typed IR32 | Machine packet | Mature ELF | R288 ELF | Converter median | R287 emitter median |
|---|---:|---:|---:|---:|---:|---:|
| Straight-line `i64` | 277 B | 628 B | 436 B | 4,406 B | 0.287 ms | 0.345 ms |
| Large-constant `u64` | 321 B | 724 B | 570 B | 4,460 B | 0.234 ms | 0.257 ms |

Each median uses 39 process launches including startup. The synthetic Machine CFG has a 4,096-byte ELF/text offset and intentionally larger binary overhead. **No runtime speedup, code-size superiority or general compiler throughput claim** is made. Values are recorded in `Kru-R288-Benchmark-Results.json`.

## Release integrity

The established seven published native executables, ABI, original compiler sources and production `kru build` mode are unchanged. The R288 translator is an **additional experimental executable**, not installed into `.kru-current`. `SHA256SUMS`, `KIT.json` and native pin/inventory verification provide locally checkable integrity, **not signed provenance**. The release package includes the source, builder, executable, regression oracles, and archived R284–R287 evidence.

## Remaining high-priority v1 work

1. Export actual source SSA instruction records, effects, and all basic blocks (including backedges) rather than converting a restricted IR32 straight-line block.
2. Integrate actual PHI placement into real source Machine CFGs, not a synthetic two-edge oracle; then eliminate stable-slot assumptions with full live-in/live-out calculation.
3. Implement GPR/XMM interference, physical allocation, spill splitting/coalescing, call clobbers, aggregate/FFI ABIs and generalized frame layout.
4. Complete ownership, error/unwind, FP semantics, DWARF, CPU-adaptive multiversioning, vectorization, bootstrap and QEMU compatibility verification.
5. Prove source differential semantics and clean native bootstrap parity before retiring the mature backend.

**R288 is an incremental, real source-derived code-generation bridge—not a full Kru v1.**
