# Kru R239 — Developer-controlled native compiler resource budgets

**Date:** 2026-11-16  
**Starting point:** Kru R238's pinned, syscall-only GNU-assembly x86-64 wide backend and native public CLI  
**Status:** Working incremental release, verified by new source/output/memory boundary tests and inherited compiler regression suites. **Not** an unlimited, fully dynamic compiler or Kru 1.0.

## Goal and implemented resource profiles

The compiled Kru toolchain has a developer-controlled **maximum**, not eager, unbounded allocation. To make a larger project legal, rebuild the native compiler with an explicit profile:

```sh
# From kit root (GNU as, GNU ld, sha256sum, perl, POSIX shell)
sh tools/development/rebuild_r239_budgets.sh \
  --functions 4096 --input-mib 8 --output-mib 16 \
  --string-bytes 65535 --locals 8192
./kru build project.kru project.elf
cat compiler/machine/resource_budget_r239.txt

# Restore the included compact profile
sh tools/development/rebuild_r239_budgets.sh \
  --functions 512 --input-mib 4 --output-mib 8 \
  --string-bytes 32768 --locals 4096
```

| Resource | Included profile | Developer-selectable range | Implementation |
|---|---:|---:|---|
| Total functions | 512 | 256–65,535 | Native IR function directory, ABI, debug, SSA, source metadata tables all share the same bound (inherited R238) |
| Input (source or serialized IR) | 4 MiB | 4–256 MiB | Native bounded read into zero-initialized compiler workspace; accepts file of **exactly** the specified length, rejects 1 additional byte |
| Emitted ELF/output arena | 8 MiB | 8–512 MiB | Zero-initialized virtual compiler workspace; generated ELF receives no unneeded arena data |
| UTF-8 string literal pool | 32,768 bytes | 256–65,535 bytes | Compiler pool, input trailer verifier and source parser now share one bound |
| Lexical source-local slots per function | 4,096 | 4,096–8,192 | Source locals, moved-owner indices, and DWARF active-local table use the same capacity |

All limits are **toolchain build-time choices**, not yet per-file annotations. The public CLI automatically invokes the pinned wide compiler when the narrower frontend encounters its established capacity errors. An old `rebuild_r238_capacity.sh` entry point remains usable but delegates to the R239 profile builder and resets the other budgets to their small defaults.

### Native resource allocation and memory behavior

1. The function, source, output, local, owner, string, SSA/debug arrays remain `.bss` (zero-filled) virtual memory; the Linux kernel commits resident pages only when accessed. An increased setting does **not** copy its entire capacity into the compiler executable or emitted Kru programs. This design still reserves address space and does not mean unlimited memory is free.
2. R238 preserved the source file temporarily inside `outbuf+4 MiB`. That region is also used for SSA lowerings, making input sizes greater than 4 MiB unsafe. R239 instead uses an **on-demand anonymous `mmap` of exactly the source length** for the source snapshot. It allocates and copies the snapshot only in the default source-compile path, not raw Machine-IR compilation. The compiler is one-shot, so the operating system reclaims the mapping on process exit. This avoids a permanent extra gigabyte-scale array while preserving FIFO/renamed-source retry behavior.
3. The 4-MiB input read boundary is corrected: a one-byte probe determines whether exactly-capacity input reached EOF. Input of exactly N bytes is valid; N+1 is rejected, with no output published.
4. The previous independent 32,768-byte trailer verifier is updated to use the configured string capacity. Without this change, enlarging the source-side string pool would misleadingly appear to succeed but still reject the resulting packet.
5. Explicit input, string-pool, local-slot and final output errors replace generic source or Machine errors on those failure paths. The compiler's preexisting generic errors on *other* resource limits remain as-is.

**Important:** The compiler's output scratch layout, SSA scratch table, per-function register/record layout and Machine packet format are **not** dynamically expanded by these options. A larger source or output budget does not magically remove those limits. The nominal 65,535 function-ID and 65,535-byte string fields are width restrictions, not performance recommendations. The public CLI may still use its old narrow fast path for programs that fit its own requirements.

## New integration verification

`python3 tests/r239_resource_budgets.py` passed:

- 512-, 1,024- and 65,535-function configurations; input profiles of 4, 8 and 256 MiB; output profiles of 8, 16 and 512 MiB, all with an identical **99,024-byte** backend ELF.
- Successful native build and execution with all three size profiles.
- A synthetically padded source file of **exactly 4 MiB** compiled and ran. A file of **4 MiB + 1 byte** was denied with a resource error and no result file. A **5 MiB + 42 byte** file compiled with the 8-MiB profile.
- A `puts` literal of **32,768 bytes** worked at default capacity; 32,769 bytes were rejected by the default; **40,000 and 65,535 bytes** compiled and emitted byte-exact output in the larger string profile.
- 501 total function definitions in the default profile, and 1,001 definitions in the 1,024-function profile, with executable high-index calls.
- The default 4,096-local profile rejected a **5,000-local declaration** program. With 8,192 locals the same source compiled and ran; a native `--debug` build also compiled and executed correctly.
- 12 invalid resource configurations were rejected **before** mutating the published compiler or CLI binaries.
- The public `kru build` path was separately exercised after increasing capacity: it built and ran the 5-MiB source, the 40,000-byte literal and the 5,000-local program.

The largest configured output size was **assembled, linked, and exercised with a small program**. A generated output exceeding 8 MiB was *not* created for an output-capacity boundary test. Do not interpret the configurable output cap as proof that all underlying internal IR or debug-stage scratch tables grow to that size.

### Inherited regression checks on R239

| Check | Result |
|---|---|
| R238 function-capacity suite, including 4,001 definitions | PASS |
| R205 mixed SysV floating ABI and DWARF formal locations | 64 PASS |
| R217 owned parameters, move/cleanup/rejections | 272 PASS |
| R228 raw CFG oracle against interpreter | 2,500 PASS |
| R228 ownership and overlapping buffer oracle | 2,800 PASS |
| R228 generated CFG lowering and typed IR | 768 PASS |
| R236 single byte-map differential | 7,892 PASS |
| R236 two-node byte-map differential | 7,728 PASS |
| R237 three-stage byte-map differential | 25,557 PASS |
| R237 two-source byte-map differential | 2,652 PASS |
| R237 source-to-Machine replay parity | PASS (semantics; optimized code is not byte-identical) |
| Baseline x86-64 ISA checks, compiler and native CLI | PASS |

These suites test representative correctness and compatibility. They are not a mathematical proof of full-language safety. The deep allocator differential was not rerun for this release; the release does not claim it passed.

### Footprint observations

- Included default pinned native compiler `kru-wide180`: **99,024 bytes**, same as configured maximum profile.
- Public native CLI `kru`: **44,424 bytes** after the updated R239 version banner (size may differ from R238; not a performance comparison).
- Illustrative `time` measurements on this host: tiny source peak compiler RSS about **512 KiB**; 5-MiB padded source with 8-MiB profile about **10,624 KiB** RSS; 5,000 local declarations with 8,192-local profile about **2,048 KiB** RSS. One-shot `time` runs are not stable enough to quote as median compile-latency claims.
- Source/ELF capacity settings are reserved `.bss` virtual space, not fixed resident memory or emitted-program bloat. The large source snapshot is allocated only when needed.

## Remaining structural ceilings requiring further work

This release intentionally **does not** claim unrestricted arbitrary function counts, SSA nodes, virtual registers, source symbols, allocator records, debug records or target output. In particular:

1. Function ordinals and some instruction IDs remain **16-bit**. A 32/64-bit versioned Machine IR and all verifier/lowering paths must be migrated together, preserving old packet readers or an explicit format version.
2. The Machine record count remains limited by 16-bit counts, with **16,383 records per function** in current verifier/backend paths. The source compiler uses a fixed per-function record arena and dense allocator metadata. Raising just one number would introduce out-of-bounds hazards.
3. The SSA graph has fixed node/edge and staged-packet scratch areas. A future tier should reserve arenas based on actual input requirements and keep independent typed, ownership, debug and CFG correctness proofs.
4. String length fields are 16-bit; literals longer than 65,535 bytes need a wider trailer contract, including relocation and write semantics.
5. This is an x86-64 Linux native compiler. QEMU cross-generation execution, full ABI/ownership generality, and completely general vectorization remain unfinished.
6. Output-capacity bounds remain conservative and some intermediate stages use fixed-size buffers. An unsupported profile or program should be rejected rather than assumed to scale because `.bss` is larger.

**Architectural next step:** introduce a versioned 32-bit-index IR, a validated resource manifest in the source/build API, independently size-checked `mmap` arenas for records, values, edges, symbol tables, debug and output staging, and explicit transactional output publication. Maintain a genuinely compact no-frills default mode, expand only the declared data structures, and retain compatibility-mode readers for older IR packets. That is the engineering path to far larger programs without eagerly allocating huge tables.

## Reproduce

```sh
python3 tests/r239_resource_budgets.py
python3 tests/r238_function_capacity.py
sh tests/r180/check_baseline_isa.sh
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
sha256sum -c SHA256SUMS
```

Python is used only for optional test/benchmark/archive tooling. Kru's executable compiler and generated programs remain standalone native code; assembling the toolchain uses GNU `as` and `ld` as in prior releases.
