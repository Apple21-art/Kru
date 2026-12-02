# Kru R240 — Linked Source Block Arena & Resource Diagnostics

**Base:** R239 native x86-64 Linux syscall-only compiler. **Build date:** 2026-11-16.  
**Status:** Tested incremental release. **Not** a complete chunked-IR/SSA compiler, general vectorizer, ARM/GPU backend, or self-hosted Kru 1.0.

## Implemented in the compiler (not a mockup)

1. **Source-retry snapshot now uses linked blocks** in the assembly-native compiler. The previous R239 whole-source anonymous mmap is replaced with a chain of blocks with 16-byte headers (`next:u64`, `used:u64`), each holding up to **1 MiB** of source data. The last allocation is sized to the remaining data. Blocks are allocated with native Linux `mmap` and reclaimed on one-shot compiler exit. When the verified SSA pipeline needs its legacy retry, the compiler reconstructs the exact original source into its input buffer in order from the immutable block chain.
2. **Tiny-source fast path:** sources <= 4,096 bytes use one preallocated 4 KiB block plus header in `.bss`, avoiding mmap. This is a deliberately small exception to all-dynamic allocation. **The large input/output/SSA/compiler tables remain fixed `.bss` arrays.**
3. **Developer opt-in resource report:** `./kru-wide180 input.kru output.elf --resource-report` prints total function definitions, total typed Machine records, source bytes, allocated snapshot blocks, and the **five largest functions by IR record count and source identifier**. Raw Machine-IR compilation reports total function and record counts. These are **record counts, not measured per-function resident RAM**.
4. **Function-specific exhaustion errors:** source local-variable and string-pool budget failures now identify the function being compiled and leave no failed output file. The ordinary resource-profile rebuild workflow remains intact.
5. **Reproducible build:** `sh tools/development/rebuild_r240.sh` accepts the same `--functions`, `--input-mib`, `--output-mib`, `--string-bytes`, and `--locals` options as R239 and repins the self-contained native public CLI. The old R239 script remains present for compatibility.

### Example

```text
$ ./kru-wide180 example.kru example.elf --resource-report
kru resources: functions=3 records=15 input-bytes=111 source-blocks=1
  function #1 f: 8 records
  function #0 main: 4 records
  function #2 g: 3 records
```

The source report runs before serialization overwrites the input buffer, so function identifiers have not gone stale. A raw packet has no source identifiers; it gets a raw summary instead. Reports are opt-in and write to stderr without changing program stdout.

## Test evidence

- New `tests/r240_block_arena.py`: **7 lengths** including exactly 1 MiB, 1 MiB + 1, exactly 2 MiB, 2 MiB + 37, and 4 MiB + 1; **14 successful normal and forced-retry compilations**, matching expected executable exit codes and expected block counts. The forced-retry binary is an **assembly-time test variant only**; production does not have forced retry enabled.
- New tests: configured input-cap denial leaves no output; report is absent unless requested; typed-IR export and raw replay still work; an excess-local program names the correct function before failing without publishing an ELF.
- Inherited `tests/r239_resource_budgets.py`: profiles and exact-size input, string and local boundaries passed, including 5 MiB sources, 65,535-byte strings, 5,000 locals, 1,001 function source builds and invalid-profile denials.
- Inherited `tests/r238_function_capacity.py`: configured 512-function cap and 4,001 high-index functions tested; debug, public CLI and SSA entry points passed.
- Inherited R229 straight-line SSA/allocator scaling through 1,800 loop values passed.
- Inherited R205 SysV f64/DWARF: **64** checks passed. R217 owned-argument ABI: **272** checks passed. Baseline x86-64 ISA scan passed for both native compiler and CLI.
- R228 Machine CFG: **2,500** interpreter comparisons passed; memory/view: **2,800** oracle executions passed; generated CFG lowering: **768** comparisons passed.
- R236 single-map SIMD: **7,892** optimized-versus-scalar cases passed; R236 two-node SIMD: **7,728**; R237 three-node SIMD: **25,557**; R237 dual-load SIMD: **2,652**. Total listed SIMD differential executions: **43,829**. These are path-oriented tests, not proof of total language correctness.
- R237 raw/source Machine replay preserved observable behavior on its source/packet cases; source and packet SIMD output are not byte-identical.

## Footprint and performance (limited observations)

| Measure | R239 baseline | R240 |
|---|---:|---:|
| Native compiler executable | 99,024 B | **103,120 B** |
| Native public CLI executable | 44,424 B | **44,424 B** |
| 25-byte source: median build with launches (interleaved, 100 samples each) | 0.650 ms | **0.664 ms** |
| 4 MiB synthetic source: peak RSS in one GNU `/usr/bin/time` run | 8,576 KiB | **8,576 KiB** |

The tiny-source results overlap in run-to-run variation; **there is no demonstrated compile-speed win**. The 4 MiB memory value is one observation, not a reliable upper bound. This iteration primarily improves the memory architecture and resource observability. Generated programs do not contain the snapshot arena. The compiler executable is 4 KiB larger due to the intentionally small inline block.

## What remains from the 1.0 checklist

**Not implemented here:** source-level `auto` keyword and dynamic SSA node/edge allocation; full-language unified HIR/SSA; wide/versioned Machine IR; full typed SLP, general alias/dependence legality, floating-point SIMD and a dynamic profitability model; FMV/CPUID runtime dispatch; FMA transforms with strict IEEE semantics; non-temporal-store and prefetch policies; complete unbounded GPR/XMM allocation; complete libm, aggregate FFI, escape analysis, networking/graphics/audio or crypto; ARM64 and GPU backends; self-hosting and 186-generation fixed-point bootstrap.

The existing x86-64 backend still has 16-bit IDs, a 16,383-record-per-function limit, capped string length and other fixed tables. R240 **does not remove those restrictions**. Increasing compiler capacities is not equivalent to supporting unbounded IR or programs.

### Recommended next implementation order

1. Introduce **versioned wide typed Machine IR** and compatibility readers; migrate all verifier, codegen and debug indices together. Preserve deterministic output and explicit errors.
2. Replace each major `.bss` typed-IR/SSA table with independently budgeted, dynamically growing block arenas. Unlike the source snapshot, these need stable handles/indices rather than naked pointers because their storage grows. Add overflow, memory-fault and rollback tests.
3. Add a real `auto` source/build directive that enables block-backed compilation with a **declared global memory ceiling** and profiler accounting. Keep strict fixed-budget mode.
4. After coherent full-language SSA exists, build generalized vector SSA with dependence/trap proofs and conservative profitability modeling. Then CPU-specific function versions and runtime CPUID dispatch.
5. Extend ABI/ownership/IEEE, standard library and other targets. Add QEMU and hardware compatibility runs, and only later attempt deterministic Kru self-hosting with a generation-by-generation hash audit.

**Engineering cautions:** FMA contraction changes rounding for some expressions; strict IEEE mode must not silently contract arbitrary `x*a+b`. Non-temporal stores and software prefetch can *reduce* performance and need measured threshold/alias safety. Graph coloring does not guarantee 'perfect' spill decisions. Direct GPU dispatch still needs OS/device-driver interfaces even if CUDA/Vulkan SDK dependencies are avoided. Reaching a 186-generation byte-identical bootstrap fixed point is a repeatability check, not by itself proof of a correct compiler.

## Reproduction

```sh
sh tools/development/rebuild_r240.sh
python3 tests/r240_block_arena.py
python3 tests/r239_resource_budgets.py
python3 tests/r238_function_capacity.py
python3 tests/r229/compile_scaling.py
sh tests/r205/sysv_float_and_dwarf_locations.sh
sh tests/r217/native_owned_parameters.sh
python3 tests/r228/raw_cfg_oracle.py
python3 tests/r228/memory_oracle.py
python3 tests/r228/native_ssa_cfg.py
python3 tests/r236_native_byte_maps.py
python3 tests/r236_native_chain_maps.py
python3 tests/r237_native_chain3.py
python3 tests/r237_native_dual_load.py
python3 tests/r237_machine_replay.py
sh tests/r180/check_baseline_isa.sh
sha256sum -c SHA256SUMS
```

GNU `as` and `ld` are toolchain-build prerequisites. The shipped native compiler and its generated executables do not require Python, C, LLVM or a runtime VM. Python is used for reproducible regression tests and packaging only.
