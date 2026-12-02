# Kru R249 Engineering Report — Verified SSA to Wide Native Bridge

**Date:** 2026-11-16  
**Base:** R248 working kit  
**Implementation:** freestanding GNU x86-64 assembly, native Linux syscalls  
**Status:** tested incremental source/SSA/backend integration; **not** complete full-language wide SSA or Kru 1.0.

## Objective and actual result

R248 maintained two source-to-native pipelines: its established typed
HIR/SSA/CFG optimizer feeding the legacy native encoder, and an opt-in
`wide-native` source-to-IR32 route that deliberately bypassed SSA lowering.
R249 adds **`kru ssa-wide-native SOURCE.kru OUTPUT.elf`**, which runs the
established typed HIR + verified SSA/effect/CFG lowering and revalidates its
Machine result before serializing IR32 into the native wide backend. The
compilation happens in one freestanding native process, with no intermediate
file or host language. The existing commands are kept unchanged.

This is a working shared handoff, **not** the finished unified dynamic IR:
the SSA stage retains fixed ID widths and graph capacities, and the wide
backend is not fully general. R249 makes that remaining gap testable.

## Code changes

| Component | Change |
|---|---|
| `wide179.S` | Added mutually exclusive `--ssa-wide` option; routes source to HIR/SSA mode 10 with the mandatory effect-verification flag; waits for SSA-Machine revalidation before IR32 serialization. |
| `wide179.S` | Rejects raw IR32, KRHIR228, and KRMAC178 packets when `--ssa-wide` is requested; no invalid IR bypass. |
| `wide242_ir32.S` | Reuses the existing canonical exporter and in-process IR32 handoff without changing the wire format. |
| `commands165.S` | Exposes a pinned `ssa-wide-native` command without changing `wide-native` or `build`. |
| `tests/r249/` | Differential source-vs-explicit-SSA-replay executable byte comparisons, recursion/f64, large function directory, fail-closed inputs and old fast-path parity. |
| `benchmarks/r249/` | Interleaved end-to-end native compilation samples and source. |

No C, LLVM, or Python is introduced into the compiler or its generated
executables. Python is used only for host-side test/benchmark harnesses.

## Verification observed

- **67 R249-specific groups passed:** 48 randomized typed integer source
  arithmetic cases, 9 recursive cases, 4 mixed f64 helper cases, one
  501-function call graph, four provenance/fail-closed rejection checks,
  and old fast-path CLI/native ELF-byte parity.
- For supported cases, `ssa-wide-native` emits **byte-identical executables**
  to `emit-ssa-machine` -> `emit-ir32` -> `wide-native`. Expected process
  exit codes are checked after both executable builds.
- R247 wide-call suite: **348 groups passed**. R248 recursive/f64 suite:
  **144 groups passed**.
- R246 wide-integer/loop suite: 500 randomized arithmetic programs, 96
  randomized loops, 65K–150K-record stress and malformed-packet checks passed.
- R244 wide SSA-CFG suite: **43 groups passed**; R228 CFG-lowering suite:
  **768 generated execution comparisons**, 17 loop-input trials, 38 legacy
  executable pairs and related type/rejection checks passed.
- R237 two-source SIMD **2,652** and triple-chain SIMD **25,557** optimized-
  vs-scalar comparisons passed; legacy R205 SysV f64 ABI/DWARF: **64 checks**.

## End-to-end compile times

40 interleaved measured samples per command and workload, including CLI
startup and executable generation. Host/VM timing is noisy; use the raw CSV
for comparisons and do not interpret tiny differences as universal gains.

| Source workload | `wide-native` | `ssa-wide-native` | `build` |
|---|---:|---:|---:|
| Tiny program | **0.591 ms** | 0.661 ms | 1.957 ms |
| Recursive helper | **0.582 ms** | 0.656 ms | 1.919 ms |
| 501-function chain | **2.249 ms** | 3.465 ms | 4.892 ms |

**Interpretation:** The new path buys explicit verified SSA/CFG integration,
not a faster compiler. The old fast route is about 1.5x faster for this
501-function synthetic case, so it is preserved. Wide backend stack-slot
emission, general register allocation, code-size and runtime optimization
remain open performance work.

## Architectural boundaries / release claims

- The full-language frontend can represent more operations than R248's
  strict wide native emitter. Valid `if` joins with modified variables,
  loop-carried updates, memory ownership, buffers and external ABI shapes
  may still fail the new mode. This is **not** a silent fallback to the
  legacy backend; such cases reject without executable publication.
- `KRMIR242` uses 32-bit IDs after SSA lowering, but the **earlier** R228
  HIR/SSA/typed Machine pipeline remains bounded and may reject functions
  with too many records or values. It is not dynamically wide end-to-end.
- A graph-coloring register allocator with general XMM/GPR spilling is
  not present in the wide native emitter; it currently uses virtual-register
  memory slots with specialized scalar lowering.
- IEEE/libm, aggregate/external FFI, generalized SIMD/CPU multiversioning,
  ARM64, direct GPU compute and self-hosting remain unfinished.

## Rebuild and reproduction

```sh
sh tools/development/rebuild_r249.sh
python3 tests/r249/test_ssa_wide_native.py
python3 benchmarks/r249/compare_compilers.py --samples 40
./kru ssa-wide-native example.kru example.elf
```

`rebuild_r249.sh` updates the pinned native CLI after compiling the
assembly backend, while keeping the developer-controlled resource budgets.
