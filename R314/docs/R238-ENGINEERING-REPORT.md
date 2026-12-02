# Kru R238 — Developer-configured native function capacity

**Date:** 2026-11-16  
**Release type:** Tested incremental source-and-binary release, continuing directly from Kru R237  
**Scope:** Eliminate the inherited 256-function ceiling in the assembly-native wide compiler and the public native build path, without proportionately increasing the generated program's memory allocation or compiler image size.

## Developer operation

The release ships with **512 total function slots** (including `main`) in the pinned native wide backend.

```sh
# From the working-kit root:
./kru version
./kru build myproject.kru myproject.elf
./kru check myproject.kru

# Select capacity BEFORE a project build (native assembly toolchain rebuild):
sh tools/development/rebuild_r238_capacity.sh 4096
./kru build myproject.kru myproject.elf

# Inspect the currently configured capacity:
cat compiler/machine/function_capacity_r238.txt

# Revert to the included resource profile:
sh tools/development/rebuild_r238_capacity.sh 512
```

The command requires GNU `as` and `ld`, POSIX shell and standard hash/pinning utilities. **Compiling and running Kru projects still uses the native assembly compiler and Linux syscalls, not a Python/LLVM/GCC compiler backend.** Python is used only by the optional test and benchmark harnesses. The compiler's executable is rebuilt with the desired maximum; this is **not a runtime allocation of that many functions**, nor does it allocate such a table inside emitted programs. The `kru` CLI is repinned to the rebuilt compiler automatically. This is toolchain configuration rather than a per-file source declaration.

R238 accepts values from **256 to 65,535 total function slots** in the public capacity profile. Capacity includes all function definitions (helpers plus `main`). A value smaller than 256 is intentionally rejected by the profile script because the existing narrow public frontend can already accept 256, making a lower wide-only limit internally inconsistent.

## What changed

1. `compiler/machine/wide179.S`: assembly constant `KRU_MAX_FUNCTIONS`, Machine IR function-bound check, seven compiler metadata tables sized by the chosen function count, and a precise over-capacity error.
2. `compiler/machine/wide185_module.S`: source-function and argument tables now derive capacity from the same constant; source scan diagnoses a configured limit rather than a misleading syntax error.
3. `compiler/machine/wide217_owned_params.S`, `wide223_ssa.S`: ownership and SSA function tables are sized consistently.
4. `wide202_debug.S`, `wide204_debugnames.S`, `wide206_debug.S`, `wide205_sysv_float_abi.S`: debug names, slots, and **SysV parameter displacement metadata** use the same capacity. The previously missed ABI-debug table caused crashes above 256 definitions in debug mode; the fix is regression tested.
5. `compiler/native_driver/auto184.S`: when the narrow public compiler reports its exact 256-function capacity diagnostic, the existing transactional fallback retries the pinned wide compiler. If the chosen wider capacity is also exceeded, the user receives the **configured** maximum, and no broken output is published.
6. `tools/development/rebuild_r238_capacity.sh`: developer-owned GNU-assembly capacity rebuild and pinned public CLI regeneration.
7. `tests/r238_function_capacity.py` and `benchmarks/r238_function_capacity.py`: exact boundary, public CLI, source/SSA/debug, large-callee-ID, file size, timing and RSS checks.

## Capacity and correctness evidence

| Configured total slots | Tested source | Status |
|---:|---:|---|
| 512 | 501 definitions | PASS: direct wide compiler, public `kru build`, `kru check`, `kru run`, IR emission, debug, SSA-CFG/SSA-check |
| 512 | 512 definitions | PASS, exact configured boundary |
| 512 | 513 definitions | Correctly rejected, explicit configured-capacity message; no executable published |
| 1,024 | 1,001 definitions | PASS: native build and execution |
| 2,048 | 2,001 definitions | PASS: native build and execution |
| 4,096 | 4,001 definitions | PASS: native build and execution, including calls to high-numbered helper functions |
| 65,535 | Small valid source | PASS: configured compiler assembles and links; on-disk backend size unchanged |

The high-index fixtures contain thousands of distinct functions called by `main`. The compiled ELFs were executed and their return statuses compared against independently calculated expected values. The release also rejects invalid capacity arguments (0, 1, 255, 65,536 and non-numeric input).

## Compiler size, memory, compile latency

Across profiles of 256, 512, 4,096 and 65,535 functions, the **native wide executable was 99,024 bytes** on disk. The public `kru` CLI is 44,432 bytes. The large compiler metadata areas are in zero-initialized `.bss`: they reserve address space but do not embed zero bytes in the binary, and committed RSS depends on actual accesses. This does **not** mean an enormous capacity setting is free of virtual-memory reservation or runtime cost if the program uses it.

One repeatable measurement on this host (7 measured direct-compiler executions after one warmup, median; time includes process launch):

| Helpers | Total definitions | Median compile + launch | Median peak compiler RSS | Result ELF bytes |
|---:|---:|---:|---:|---:|
| 100 | 101 | 2.527 ms | 640 KiB | 7,714 |
| 250 | 251 | 2.879 ms | 896 KiB | 19,120 |
| 500 | 501 | 4.433 ms | 1,152 KiB | 38,264 |

An additional 4,096-slot compiler compiling **4,001 definitions** had a median ~91.18 ms compile + launch, ~5,632 KiB peak RSS and produced a ~306,932-byte ELF on a five-run measurement. Host scheduling and memory accounting can affect these small process measurements. These examples are a function-count scaling benchmark, **not** evidence that real-world large applications will always have such compile times.

The output executable naturally grows when it contains thousands of actual helper functions; it does not grow merely because the compiler *supports* a high capacity.

## Inherited regression validation (same rebuilt R238 compiler)

- Baseline x86-64 instruction-set scan: PASS for both `kru` and `kru-wide180`.
- R205 SysV floating-point ABI and DWARF location checks: **64 PASS**.
- R217 native owned-parameter ABI/move/cleanup tests: **272 PASS**.
- R228 raw CFG differential oracle: **2,500 programs PASS**.
- R228 memory/ownership oracle: **2,800 executions PASS**.
- R230–R237 selected vectorizer, optimizer, and replay suites (including 7,892 R236 map cases, 25,557 R237 three-stage cases and 2,652 R237 two-load cases): **PASS**.

Prior tests with baked-in historical version lists were updated to recognize R238; these changes do not alter compiler output semantics. All direct reported checks above completed; they were not inferred from a partially completed combined run.

## Architectural limits still present

**R238 is not literally unbounded.** It fixes the 256-function ceiling by letting the developer choose a larger bound, but the current Machine IR encodes function indices using 16 bits. Therefore the supported range stops at **65,535 total definitions** pending an intentional IR/ABI format migration. Other constraints remain independent of function count, including the per-function Machine record/register limits, source/packet buffers, and some parser, symbol and module capacities. An attempted 8,001-definition fixture failed through a separate source-compilation path; it has **not** been validated as scalable to 8,001 definitions.

To remove remaining hard ceilings without arbitrary gigabyte-scale static arrays, the next architecture should have *explicit developer budgets* for each compiler arena (functions, source bytes, symbols, records and generated code); use 32- or 64-bit indices where the IR needs them; allocate/grow the corresponding compiler workspace only to the configured budget; and fail early with a precise per-resource diagnostic. This requires a broader compiler redesign and is **not** claimed here.

## Reproduce

```sh
python3 tests/r238_function_capacity.py
python3 benchmarks/r238_function_capacity.py 7
sh tests/r180/check_baseline_isa.sh
sh tests/r205/sysv_float_and_dwarf_locations.sh
sh tests/r217/native_owned_parameters.sh
python3 tests/r228/raw_cfg_oracle.py
python3 tests/r228/memory_oracle.py
sha256sum -c SHA256SUMS
```

When repeatedly using the **direct** `kru-wide180` compiler, remove the previous output first: the native direct emitter deliberately uses exclusive file creation. The `kru build` command manages normal output publication through its native driver.

**Status:** R238 resolves the specific 256-function limit using a developer-provisioned bounded resource, with verified compiler/CLI correctness and measured low-memory scaling. It is an incremental release, not an unrestricted Kru 1.0 compiler.
