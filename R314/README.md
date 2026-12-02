# Kru R314 native compiler and standard library

See [R314-README.md](R314-README.md) for fixed arrays, runtime bounds checks and Adler-32.

# Kru R292 — Integrated compiler development (NOT v1-complete)

**New:** a native assembly Machine-SSA ELF can return normal process exit
status, and an opt-in transparent compatibility route exposes all mature
source backend capabilities while explicitly reporting fallback. A broad
feature/ABI/DWARF regression gate records the remaining replacement gaps.

See [README-R292.md](README-R292.md) and
[Kru-R292-Engineering-Report.md](Kru-R292-Engineering-Report.md).

---

# Kru R291 — dual runtime input experimental Machine path

R291 adds native-assembly compilation of two ordered `getc()` reads into
verified runtime comparison and Machine PHI output. It is opt-in and does not
replace `kru build`. See `Kru-R291-Engineering-Report.md` and
`tools/experimental/r291/README.md` for the exact supported scope.

```sh
sh tools/experimental/r291/run_regressions.sh
sh tools/experimental/r291/build_source.sh tests/r291/dual_compare.kru /tmp/dual291.elf
printf '\003\002' | /tmp/dual291.elf | od -An -tu8  # 7
```

**Kru v1, self-hosting and legacy retirement remain incomplete.**

---

# Kru R290 experimental runtime-input source lowering

New, opt-in assembly-native development tools accept a bounded real-source
`if getc() > C`, `< C`, `== C`, `!= C`, `>= C`, or `<= C` branch with a runtime byte predicate and
produce a compact x86-64 ELF. The mature `kru build` and existing R289 tools
remain unchanged. See `tools/experimental/r290/README.md` for full protocol,
correctness bounds and how to test. **Kru v1 is not complete.**

---

## R288 experimental source-derived Machine SSA

The optional native R288 translator converts a **restricted straight-line**
`i64`/`u64` typed IR32 program from the existing Kru frontend into a
`KCFG284!` Machine-SSA packet and generates an executable through the native
R287 emitter. This is the first bounded Machine path fed by real Kru source
operations instead of a hand-authored packet, **not** general CFG/SSA lowering.

```sh
sh tools/experimental/r288/build_source.sh tests/r288/fixtures/simple64.kru /tmp/r288-simple.elf
/tmp/r288-simple.elf | od -An -tu8
```

See [R288 engineering report](Kru-R288-Engineering-Report.md) for the strict
allowlist, tests and remaining v1 gates. Production `kru build` is preserved.

# Kru R287 — Four-way native SSA allocation and pure-definition DCE (experimental)

R287 extends the bounded native `KCFG284!` v2 Machine-SSA emitter with four
physical RHS registers per class and an exact backward pure-scalar DCE pass.
The seven production-generation binaries, default `kru build` and legacy
retirement gate remain unchanged. Run:

```sh
sh tools/experimental/r287/run_regressions.sh
```

See `Kru-R287-Engineering-Report.md` and
`tools/experimental/r287/README.md`. **R287 does not finish Kru v1.**

---

# Kru R283 — Native Machine-CFG branch and PHI linker

R283 adds `kru-phi-cfg-link`, a **native x86-64 assembly** tool that links two
real R282 predecessor-edge fragments into an executable, bounded two-way CFG.
It validates complete `KMCF282!` packets before emitting bytes, places and
relocates true/false branch targets and both successor jumps, and writes a
64-bit PHI output slot from the shared successor. The output is a static,
read-only/executable ELF with a non-executable stack. Real Kru source can
supply the SSA PHI edges via `ssa-edge-native` and `kru-phi-machine`.

**Architecture boundary:** this is a minimal CFG execution oracle, NOT a full
Kru function emitter. The true compiler `build` path is unchanged and the
legacy retirement gate stays blocked. Source SSA definitions still do not
populate these spill slots in production, and lifetime-aware physical register
allocation, arbitrary branch insertion, ABI support, ownership and bootstrap
are still outstanding. See `compiler/machine/WIDE283.md` and
`Kru-R283-Engineering-Report.md`.

Rebuild: `sh tools/development/rebuild_r283.sh`.
Test: `python3 tests/r283/test_native_cfg_link.py`.
Check release integrity: `./kru verify` (after root migration) or
`python3 tools/development/verify_tree.py`.

---

# Kru R281 — 64-bit native call-return correctness fix

R281 fixes a concrete R280 IR32 emitter bug: the CALL primary result's stack-store width was chosen from stale type state, truncating `f64`, `i64` or `u64` results to 32 bits in some programs. The callee's independently verified return type now controls that store. The 64-bit floating-point pair-return reproduction exits **8**, not the erroneous **7**.

Native rebuild: `sh tools/development/rebuild_r281.sh`. Regression: `python3 tests/r281/test_64bit_call_returns.py`. Full release findings: `Kru-R281-Engineering-Report.md`. The R280 edge exporter and scheduler remain experimental; no full SSA-to-Machine backend is claimed. Legacy retirement stays blocked.

---

# Latest development: Kru R280

R280 adds an opt-in first-party SSA predecessor-edge export and native edge parallel-copy scheduling bridge. It **does not** yet lower these copies into the generated executable or implement physical register allocation. The production paths remain unchanged. See `Kru-R280-Engineering-Report.md` and `compiler/machine/WIDE280.md`. A known inherited f64 conditional reassignment error remains open.

---

## R279 — Native parallel-copy foundation (experimental)

R279 adds an assembly-native PHI edge parallel-copy scheduler at
`./.kru-current/kru-phi-copies`. The helper handles same-bank cycles,
multiple readers, mixed GPR/XMM banks, and 32-bit location IDs, and is shipped
with the versioned compiler generation. **It is not yet connected to the
SSA-to-Machine emitter.** The R278 native backend is unchanged; legacy paths,
production `build`, ABI, and the retirement gate are preserved.
See `compiler/machine/WIDE279.md` and `Kru-R279-Engineering-Report.md`.

## Kru R278 — forward-only CFG dead-definition refinement (experimental)

R278 extends R277's opt-in SSA-guided native DCE by using a second,
conservative backward read scan in *forward-only* control-flow graphs. It
can eliminate dead pure scalar writes even if their source register was
read earlier. Cyclic functions retain R277's stricter whole-function gate.
The full typed SSA/PHI/liveness verification and mature IR32 emitter remain
mandatory; this is **not** a new SSA-to-Machine backend or Kru v1.

```sh
sh tools/development/rebuild_r278.sh
./.kru-current/kru ssa-dce-native input.kru optimized.elf
python3 tests/r278/test_forward_suffix_dce.py
./kru verify
```

See `Kru-R278-Engineering-Report.md` and `compiler/machine/WIDE278.md`.
**Production build stays unchanged and legacy retirement remains blocked.**

## Kru R276 — native cyclic SSA32 / loop PHI proof (experimental)

R276 extends the opt-in `ssa-pair-native` proof to cyclic CFGs: stable
multi-result SSA identities across loop backedges, join PHIs, type-checked
live-phi operands, recursive liveness, and fail-closed resource limits.
`for`, `while`, nested loops, paired calls inside loops, and loop-carried
scalars are covered by differential native tests. The mature IR32 backend
**still emits the ELF**; this is not full SSA-to-Machine code generation.

```sh
sh tools/development/rebuild_r276.sh
./.kru-current/kru ssa-pair-native input.kru output.elf
python3 tests/r276/test_native_loop_ssa.py
python3 tests/r276/test_retained_dag.py
./kru verify
```

Source operand IDs remain 16-bit. General aggregates, ownership transfer,
register allocation, full DWARF, CPU multiversioning, and native bootstrap
parity are NOT solved. The legacy backend remains installed and its retirement
gate remains blocked. See `Kru-R276-Engineering-Report.md` and
`compiler/machine/WIDE276.md`.

## Kru R275 — acyclic multi-result SSA/PHI (experimental)

R275 adds opt-in, assembly-native acyclic CFG SSA proofs for two-field returns:
independent typed definitions, verified per-predecessor PHI operands and liveness.
Use `sh tools/development/rebuild_r275.sh` and
`./.kru-current/kru ssa-pair-native source.kru output.elf`.
The verified IR32 emitter still emits the ELF; loops and general SSA lowering
remain unsupported. `./kru verify` audits the complete selected generation
and symlink inventory. **This is not Kru v1; legacy retirement is blocked.**
See `Kru-R275-Engineering-Report.md` for evidence and remaining limits.

## Kru R274 — opt-in SSA32 pair proof and generation publication

R274 adds a **native assembly SSA32 value/use-def/liveness proof** for straight-line
source programs that return two scalar fields. It runs after typed IR32
verification; the mature verified IR32 native emitter still generates the ELF.
The old strict SSA pipeline stays unchanged; CFG joins, ownership and general
aggregate FFI are intentionally rejected in the new opt-in mode.

```sh
sh tools/development/rebuild_r274.sh
./.kru-current/kru ssa-pair-native input.kru output.elf
python3 tests/r274/test_native_pair_ssa.py
python3 tests/r274/test_generation_publisher.py
python3 tools/development/verify_tree.py
```

The versioned launcher `./.kru-current/kru` always resolves an executable pair
from one generation. The default rebuild does NOT replace root binaries or pin.
`--migrate-root` is an explicit, **offline-only** one-time transition; this
transition itself is NOT atomic. See `Kru-R274-Engineering-Report.md` and
`Kru-R274-Verification.json`. **Kru v1 is not yet complete and the retirement
gate remains blocked.**

---


## Kru R273 — isolated, serialized native publication

R273 replaces the R272 release builder's transient mutation of the installed
backend SHA pin with an isolated, assembler-only include overlay. A per-tree
`flock` serializes two concurrent R273 rebuilds. Failed rebuilds retain the
previous installed CLI, backend, hash pin, seed chunks and metadata. Run
`sh tools/development/rebuild_r273.sh` for the current release. The Python
scripts in `tests/r273` only exercise the build process; Kru runtime/compiler
remain native assembly and generated machine code.

**This release does not add multi-result SSA, three-field returns, 32-bit
source records, aggregate FFI, general register spilling, native bootstrapping,
or cross-generation QEMU validation. Never retire the legacy backend solely
on the strength of the release-transaction tests.**

# Kru R270 — Direct two-scalar native return ABI

R270 adds `RET_PAIR` and `CAPTURE_PAIR` to the **direct IR32 strict native backend**, allowing one call to return two verified, independently typed scalar values in `RAX` and `RDX`. Recursive returns and baseline x86-64 execution are tested; the compiler never repeats a call to synthesize a missing field. Ordinary IR32 packets skip the additional signature-preflight scan. The legacy compiler stays preserved: nominal two-field *source* returns and full external ABI are **not** implemented.

- Rebuild: `sh tools/development/rebuild_r270.sh`
- Targeted tests: `python3 tests/r270/test_pair_return_ir32.py`
- Retirement gate: `python3 tools/development/r270_retirement_gate.py` (deliberately exits 1)
- Details: `compiler/machine/WIDE270.md` and `Kru-R270-Engineering-Report.md`

---

**R263 update:** compact machine-instruction selection in strict IR32 wide-native; see `compiler/machine/WIDE263.md` and `Kru-R263-Engineering-Report.md`. Legacy retirement remains blocked.

# Kru R262 — IR32 import arena preflight hardening

**Status:** Verified incremental assembly-native compiler update, not complete Kru v1.

R262 fixes a resource-profile-dependent memory-safety weakness in the legacy IR32
compatibility importer. Before writing a converted packet, the importer checks
its exact size against the configured output and input arena limits. This is
separate from direct strict `ssa-wide-native` lowering. The 32,767-record
source limit and full ABI/aggregate/spilling/bootstrap gaps remain unresolved.

Build: `sh tools/development/rebuild_r262.sh`

Engineering report: `Kru-R262-Engineering-Report.md`

Focused test: `python3 tests/r262/test_ir32_import_preflight.py`

Legacy retirement: not authorized.

---

# Kru R261 — Randomized native symbol hashing and bucket isolation

The actual assembly-native compiler now uses a demand-created per-process seeded
64-bit hash for its function and lexical-local indexes, with full-byte name
equality and independent bucket masks. This mitigates deterministic FNV32
collision floods and fixes the small-function-profile local bucket restriction.
Generated ELF outputs remain reproducible and the native compiler's file size
is unchanged. The selected retirement gate still blocks legacy deletion.
See `Kru-R261-Engineering-Report.md` and `compiler/machine/WIDE261.md`.

# Kru R260 — Demand-indexed functions and lexical locals

R260 adds demand-allocated function-name and lexical-local indexes in native GNU x86-64 assembly. Function resolution scales substantially better on thousands of declarations; local resolution preserves scope shadowing, moved-owner tombstones, and counted-loop visibility. Default native builds now allow 4,096 functions. The compiler remains 131,792 bytes, and the generated ELF is byte-identical in nine paired R259 benchmarks. **This is not v1 or permission to remove the legacy compiler.** See `Kru-R260-Engineering-Report.md`.

# Kru R259 — SSA remap hardening on expanded graph profiles

The R258 configurable graph profiles now carry through to the older SSA-definition/Machine remap workspace. R259 makes that workspace size `4*(SSA nodes+1)` instead of hard-coding the default 131072-node capacity, strengthens its independent correspondence audit, and adds real three-profile native assembly fault-injection tests. The standard compiler remains 131792 bytes and generates byte-identical outputs on paired regression fixtures. This does **not** remove source/per-function limits or justify retiring the mature backend. See `Kru-R259-Engineering-Report.md`.

# Kru R258 — Configurable SSA graph capacity

The freestanding GNU-assembly compiler now accepts `--ssa-nodes` and `--ssa-edges` in `tools/development/rebuild_r258.sh`. Defaults are 131072 SSA nodes and 524288 SSA edges. Explicit expanded profiles are 262144 or 524288 nodes, with 1048576 or 2097152 edges. `--ssa-kib` remains the strict separate memory-commit ceiling: graph blocks are reserved virtually, with 64 KiB node/edge pages committed on demand. The hash-table size and BOTH reaching-definition lookup paths now agree with the selected profile. Rebuilt compilers remain 131792 bytes in tested configurations.

**Limits remain:** This setting does not lift the source frontend record cap, 32767-record strict SSA lowering limit per function, source language/aggregate support gaps, fixed ABI layouts or the legacy-retirement gate. Larger profiles may reserve additional virtual address space or consume more RAM on large graphs. The legacy compiler is not removed. For reproducible tests run `python3 tests/r258/test_capacity_profiles.py` and `python3 tests/r258/test_arithmetic_oracles.py`.

# Kru R257 — CPU probe correctness and footprint-safe checked-byte codegen

R257 corrects a hardware-selection defect: ERMS is independent of AVX/XGETBV
state and must be detected even when AVX is unavailable or the OS denies
YMM/ZMM state. Runtime AVX2/AVX-512 paths retain their OS-safe checks and
fallback behavior. Repeated `get`/`set` accessors now share one checked
native helper where profitable, reducing code duplication for straight-line
programs. On programs with backward CFG edges or source-level calls they stay
inline, preserving hot-loop throughput over size savings. This policy is
conservative, not a complete profile-guided cost model.

Build: `sh tools/development/rebuild_r257.sh`.
Tests: `python3 tests/r257/test_cpu_probe_and_byte_outlining.py`.
Retirement gate: `python3 tools/development/r257_retirement_gate.py`
(expected to return 1; nominal aggregates and broader ABI/ownership/debug/
resource/spilling/bootstrap parity remain outstanding). `kru build` retains
its mature backend; the strict path never silently falls back.

See `Kru-R257-Engineering-Report.md` and `compiler/machine/WIDE257.md`.

---

# Kru R253 — Native SSA Identity Proof Caching

The R253 strict SSA-wide backend memoizes proven canonical SSA node identities during the scalar fold phase, clearing only the current function's memo range and reusing temporary liveness storage. 300 sequential branch joins now compile in approximately 3 ms rather than 300 ms on the benchmark host. The mature compiler is preserved, and `kru build` is unchanged. See `Kru-R253-Engineering-Report.md`.

# Kru R252 — strict wide-native hardening and compact repeated bit-count code

R252 extends the actual assembly-native SSA -> IR32 -> ELF backend with typed
unsigned arithmetic, checked shifts, rotations, portable popcount/CTZ/CLZ,
and a shared integer-failure thunk. It fixes a CFG initialization-proof gap
for unary bit counts and selectively outlines repeated bit-count snippets to
reduce generated code size without penalizing single-use operations.

**Verified:** 1,815 targeted hardening checks, 313 shared-code/CFG checks,
inherited R242–R251 suites, and 31/31 selected source retirement samples.
**Not yet complete:** the legacy compiler is retained, and the R252 retirement
gate deliberately remains RED for full ABI, ownership, FP, DWARF, CPU and
bootstrap parity. See `Kru-R252-Engineering-Report.md` and
`compiler/machine/WIDE252.md` for detailed evidence and limitations.

To rebuild: `sh tools/development/rebuild_r252.sh`.

---

# Kru R252 — Hardened, opt-in wide SSA-native backend

R252 adds checked 32/64-bit shifts, unsigned division/remainder and compares,
portable baseline-x86-64 population counts and zero-safe CLZ/CTZ, exact integer
trap diagnostics, and faster-on-average **proof bookkeeping** by visit epochs.
This does **not** establish an end-to-end speedup: the measured 300-branch
source→SSA workload is still roughly 300 ms. R252's 1,815 counted targeted
checks and its 25-sample retirement audit are not a full-language proof.
The retirement audit currently passes 24 samples and blocks on floating-point
environment control, in addition to substantial ABI/ownership/debug/bootstrap
parity work. **Do not delete or hide the mature compiler.**

`./kru build` uses the preserved mature backend. `./kru ssa-wide-native`
selects the strict replacement without legacy fallback. Rebuild with
`sh tools/development/rebuild_r252.sh`, test with
`python3 tests/r252/test_wide_hardening.py`, and run
`python3 tools/development/r252_retirement_gate.py` (expected exit status 1).
Read `compiler/machine/WIDE252.md` and `Kru-R252-Engineering-Report.md` for
detailed scope, evidence, measured timings and limitations.

---

# Kru R251 — Native wide backend feature migration

R251 migrates checked buffers, zero-copy views, owned release, console I/O,
`sqrt64`, and signed integer division/remainder into the actual native wide
SSA backend. The R251 feature audit passes 13 selected source cases and
correctly blocks retirement for integer shifts and numerous still-unverified
full-language systems. **Do not remove the legacy backend**: `./kru build`
continues to use it, while `./kru ssa-wide-native` remains the explicitly
selected replacement-under-development. See `Kru-R251-Engineering-Report.md`,
`compiler/machine/WIDE251.md` and `tests/r251/test_feature_migration.py`.

Run `sh tools/development/rebuild_r251.sh`, then
`python3 tests/r251/test_feature_migration.py`. Run
`python3 tools/development/r251_retirement_gate.py` for a deliberately
nonzero full retirement decision.

---

# Kru R250 — Verified CFG joins in the wide SSA backend

The assembly-native `ssa-wide-native` path now supports signed i32/i64 less-than comparisons and control-flow merges proven initialized along **all incoming paths**. Its reverse-predecessor graph is allocated lazily and is not used by small straight-line programs. The public `kru build` still uses the legacy backend because R250 has **not** achieved full language parity. The retirement gate currently blocks that deletion for buffer operations, ownership, libm and console output. See `compiler/machine/WIDE250.md`, `tests/r250/test_cfg_wide_parity.py`, `tools/development/r250_retirement_gate.py`, and `Kru-R250-Engineering-Report.md`.

# Kru R249 — Verified SSA to wide-native bridge

The opt-in `./kru ssa-wide-native SOURCE.kru OUTPUT.elf` command now shares the native typed HIR, SSA value/effect verification and CFG PHI lowering pipeline with the 32-bit IR32 native emitter. The old `wide-native` command is unchanged, preserving its fast-path output and compilation costs. The new route is **not** yet a full-language, unlimited wide SSA compiler: 16-bit SSA record/value limits and the wide backend's conservative control-flow verifier remain independent restrictions. Unsupported programs reject cleanly. See `compiler/machine/WIDE249.md`, `tests/r249/test_ssa_wide_native.py`, `benchmarks/r249/timings.csv` and `Kru-R249-Engineering-Report.md`.

# Kru R248 — Recursive wide-native lowering and SSE2 f64

R248 extends the native IR32 backend with safe self/mutual recursion, activation-local register frames with a stack-to-mmap budget, typed SSE2 f64 arithmetic and ordered comparisons, and conservative branch-local definition verification. Non-recursive forward-only call programs preserve R247 byte-for-byte executable output. It **does not yet** unify full-language wide SSA or complete the entire Kru 1.0 architecture. See `Kru-R248-Engineering-Report.md` and `tests/r248/test_recursive_float.py`.

---

# Kru R247 — Typed multi-function wide native codegen

The new opt-in `./kru wide-native SOURCE.kru OUTPUT.elf` pipeline directly compiles the supported typed integer source subset to `KRMIR242` and a freestanding x86-64 ELF within the native assembly compiler; no intermediate packet or C/Python/LLVM compilation is needed. `./kru wide-native INPUT.krir32 OUTPUT.elf` also supports direct IR32 input. Native calls support 0–16 typed i32/i64 arguments, **forward-only acyclic** function graphs, separate function-local register banks, and direct tail jumps. See `compiler/machine/WIDE247.md`, `tests/r247/test_wide_calls.py`, and `Kru-R247-Engineering-Report.md` for exact limits and verification. `./kru build` continues to handle the broader but bounded legacy language.

---

# Kru R246 — Executable wide IR32 integer lowering

R246 introduces **real native x86-64 ELF emission** from `KRMIR242` packets
containing more than 65,535 records and registers. Its new 32-bit path is a
verified **single-function i32/i64 subset**, with arithmetic, bitwise ops,
conditional/unconditional branches, and loops. It uses demand-paged `mmap`
register storage. The legacy full-language compiler remains unchanged for
ordinary programs. This is **not** full 32-bit SSA, all-ABI support, or 1.0.

Commands: `./kru wide-native INPUT.krir32 OUTPUT.elf` for the strict 32-bit
subset; `./kru wide-build INPUT.krir32 OUTPUT.elf` selects it automatically
when the total record count exceeds the legacy wire limit. Rebuild with
`sh tools/development/rebuild_r246.sh` (optional budget flags).

Details: [`compiler/machine/WIDE246.md`](compiler/machine/WIDE246.md),
[`tests/r246/test_wide_native.py`](tests/r246/test_wide_native.py), and
[`Kru-R246-Engineering-Report.md`](Kru-R246-Engineering-Report.md).

---

# Kru R245 — No-Narrowing IR32 Structural Inspection

R245 adds an assembly-native, low-overhead structural inspection path for the versioned `KRMIR242` transport. It reads real u32 record counts and operand fields without passing through the 16-bit legacy importer. `./kru inspect-ir32 input.krir32` checks packet layout and reports function, record, virtual-register-tag, and operand-field counts without emitting an ELF. It does **not** verify SSA/dataflow semantics or generate wide native code. See `compiler/machine/WIDE245.md`, `tests/r245/test_native_ir32_inspect.py`, and `benchmarks/r245/results.json`.

The prior R244 SSA/CFG optimizer and all existing native code generation remain unchanged. Internal Machine lowering still retains 32,767 per-function records, 65,535 total legacy packet records, and 16-bit legacy IDs. For wide executable lowering these consumers must be migrated in tandem; inspection alone does not remove the code-generation limits.

Rebuild: `sh tools/development/rebuild_r245.sh`. New tests: `python3 tests/r245/test_native_ir32_inspect.py`.

---

# Kru R244 — Collision-Free Wide SSA-CFG Lowering

This release repairs a real SSA memoization collision that prevented native
SSA control-flow lowering beyond local Machine record 16,383. The verified
`--ssa-cfg` / `kru ssa-cfg-build` path now handles large branches and loops,
including multiple high-index functions in one legacy packet. Default builds
retain R243's more compilation-efficient legacy fallback for >16K records
when branches are present; developers can opt in to explicit wide SSA-CFG.
The 32,767-per-function, 65,535-total and 16-bit wire-register ceilings
**still exist**. This is not a general 32-bit internal IR redesign.

Rebuild: `sh tools/development/rebuild_r244.sh`. Tests:
`python3 tests/r244/test_wide_cfg.py` and
`python3 tests/r244/test_allocator_parity.py`. See
`compiler/machine/WIDE244.md` and the R244 engineering report.

---

# Kru R243 — Expanded Native Machine Lowering (Verified Intermediate)

R243 doubles the actual per-function native Machine IR lowering capacity
(16,383 → 32,767 records), widens the dependent verifier, allocator, SSA and
codegen scratch structures, restores small-program SSA budget efficiency,
and retains safe legacy CFG lowering for oversized branched functions.

```sh
./kru build project.kru project.elf
./kru emit-ir32 project.kru project.krir32
./kru wide-build project.krir32 from-ir.elf
python3 tests/r243/test_wide_native.py
sh tools/development/rebuild_r243.sh --functions 4096 --ssa-kib 32768
```

This is **not** unrestricted 32-bit internal IR: the old packet still caps
per-function records at 32,767, total records at 65,535, and virtual register
IDs at 16 bits. See `compiler/machine/WIDE243.md` and the R243 report.

---

# Kru R242 — Native IR32 and Demand-Mapped Source Staging

R242 introduces a versioned 32-bit Machine IR interchange format,
checked native assembly-only export/import, demand-mapped source function and
argument tables, demand-committed record staging, and a named diagnostic for
the remaining 16,383-record source-function limit.

```sh
./kru emit-ir32 source.kru source.krir32
./kru wide-build source.krir32 output.elf
./kru-wide180 source.kru output.elf --resource-report
sh tools/development/rebuild_r242.sh --functions 4096 --ssa-kib 32768
python3 tests/r242/test_ir32_arenas.py  # development/test only
```

**Important:** the wire transport now has 32-bit fields, but the production
Machine lowering/SSA consumers still have 16-bit limits; wide values that
cannot yet be lowered are rejected without truncation. This is a verified
incremental migration, not Kru 1.0 or a complete removal of all IR limits.
See `compiler/machine/WIDE242.md` and the engineering report for the contract.

---

# Kru R241 — Demand-Committed Native SSA Arenas

R241 is an **incremental** assembly-native compiler release extending R240. It reserves stable virtual address ranges for SSA nodes and edges, then makes storage writable in 64 KiB blocks as the verified SSA graph grows. It also adds a strict developer-selected node/edge memory budget and opt-in `--resource-report` SSA allocation statistics. This is demand-committed contiguous memory, **not** an unbounded linked arena, a new IR format, or full-language dynamic SSA.

To rebuild the compiler with a 32 MiB SSA budget:

```sh
sh tools/development/rebuild_r241.sh --ssa-kib 32768
python3 tests/r241_ssa_arena.py
```

To inspect actual graph counts and allocated capacity:

```sh
./kru-wide180 examples/showcase/08_function_composition.kru /tmp/kru-example.elf --resource-report
```

The diagnostic `committed-node-bytes` / `committed-edge-bytes` are writable arena capacity, **not process RSS**. The 16-bit Machine IR and 16,383-record function limit remain. See `docs/R241-Engineering-Report.md` for measured tests and limitations.

---

# Kru R240 — Chunked source snapshots and developer resource diagnostics

**Current release: R240 (2026-11-16).** The native source-to-SSA retry
snapshot now uses linked 1 MiB (or smaller final) anonymous `mmap` slabs,
with a single 4 KiB in-image fast-path slab for tiny source files. The
compiler still uses fixed `.bss` buffers for its parser, typed Machine IR,
SSA and code generation; this release is the **first** arena integration,
not the complete dynamic compiler architecture.

Developers can inspect source compilation resource hotspots directly:

```sh
./kru-wide180 project.kru project.elf --resource-report
# Opt in to a larger build-time resource profile:
sh tools/development/rebuild_r240.sh --functions 4096 --input-mib 8 \
  --output-mib 16 --string-bytes 65535 --locals 8192
python3 tests/r240_block_arena.py
```

The report prints function names, IR record counts, source bytes and slab
count. It is **not** a heap profiler or exact per-function resident RAM
measurement. See `docs/R240-ENGINEERING-REPORT.md` for reproducible tests and
remaining roadmap milestones. Existing R239 profile scripts remain available.

---

# Kru R239 — developer-configured compiler resource budgets

**Current release: R239 (2026-11-16).** Extends R238's configurable function count to five independent native compiler resource budgets: total functions (256–65,535), source/IR input (4–256 MiB), ELF output workspace (8–512 MiB), string literal bytes (256–65,535), and source locals (4,096–8,192). These are limits on *compiler resources*, not eager allocations inside generated programs. Default values remain deliberately small. Source retry snapshots now use on-demand Linux `mmap` rather than a fixed overlapping output-buffer offset. See `docs/R239-ENGINEERING-REPORT.md` for tests, verified boundaries, safety qualifications and remaining structural IR limits.

```sh
sh tools/development/rebuild_r239_budgets.sh \
  --functions 4096 --input-mib 8 --output-mib 16 \
  --string-bytes 65535 --locals 8192
./kru build project.kru project.elf
cat compiler/machine/resource_budget_r239.txt
# Restore the compact included capacity profile:
sh tools/development/rebuild_r239_budgets.sh
python3 tests/r239_resource_budgets.py
```

**Not fully unrestricted:** the current Machine IR still uses 16-bit IDs and other fixed SSA/record capacities. R239 does not migrate those binary formats. An expanded capacity profile only provisions the resources listed above. It does not turn Kru into a fully general v1 compiler.

---

# Kru R238 — explicit developer-owned function capacity

**Current release: R238 (2026-11-16).** The handwritten assembly-native compiler now supports a **developer-selected function count** rather than the old global 256-function ceiling. The included release defaults to **512 total definitions** (including `main`). Profiles of 1,024, 2,048 and 4,096 slots were rebuilt and tested; a 4,001-function program compiled and ran with the 4,096-slot compiler. The compiler image is still **99,024 bytes** across those configurations.

```sh
# Rebuild the native compiler and repin the public CLI to your resource budget:
sh tools/development/rebuild_r238_capacity.sh 4096
./kru build myproject.kru myproject.elf
cat compiler/machine/function_capacity_r238.txt
# Restore the packaged default:
sh tools/development/rebuild_r238_capacity.sh 512
```

Capacity is specified at toolchain-rebuild time, not a source annotation. Large tables are zero-initialized compiler memory, **not allocated in generated programs**. The public `kru build` automatically selects the wide compiler when its narrow 256-function frontend is exceeded. The same capacity governs SSA, debug and ABI parameter tables. The profile range remains **256–65,535**, reflecting the current 16-bit Machine function IDs; other independent compiler ceilings still exist. The release is not an unrestricted language implementation.

See `docs/R238-ENGINEERING-REPORT.md` and `tests/r238_function_capacity.py` for exact tests, limits, resource measurements and reproduction. Inherited R237 SIMD enhancements remain intact.

---

# Kru R237 — native three-stage and dual-source SIMD

**Current incremental release: R237 (2026-11-16).** The production compiler
remains handwritten Linux x86-64 assembly and generates standalone ELFs.
R237 adds two **independently proven**, SSE2-only byte-map shapes:

- Three-stage, loop-invariant-mask chains: `dst[i] = ((src[i]^a)&b)|c`
  and all 27 combinations of three bitwise `&`, `^`, `|` operations.
- Two independent byte-array sources: `dst[i] = src1[i] ^ src2[i]`
  (also `&` and `|`, including reversed operand order). Runtime checks
  validate all source and destination extents and unsafe forward overlap.

The source-to-ELF native path emits the new SIMD shapes; SSA-Machine packet
replay may still choose the scalar path (observable results are checked).
Both preserve source-order scalar execution when vector preconditions fail,
including partial-write and checked-bounds behavior. The recognizers prove
exact Machine shapes, local scratch lifetime, and element/index type. They
are *not* full-language SSA-based dependence analysis. The vector pass does
not yet support arbitrary DAGs, cross-iteration recurrence, mixed widths,
FP lanes or runtime dispatch among target SIMD instruction sets.

```sh
sh tools/development/rebuild_r237_native.sh
./kru wide-build input.kru output.elf --baseline
./kru wide-build input.kru scalar.elf --scalar-loops
python3 tests/r237_native_chain3.py
python3 tests/r237_native_dual_load.py
```

See `docs/R237-ENGINEERING-REPORT.md` and `compiler/machine/WIDE237.md`.

---

# Kru R236 — verified native byte-expression SIMD

**Current working release: R236 (2026-11-16).** Continued from R235. The
assembly-native compiler now vectorizes selected checked byte-buffer expressions
`dst[i] = src[i] OP mask` and two-node expressions
`dst[i] = (src[i] OP1 mask1) OP2 mask2` for OP/OP1/OP2 in `&`, `^`, `|`.
Both i32-indexed loops and i64-indexed `get64`/`set64` loop shapes have
verified SSE2 examples. Dynamic and inline single-operation masks are supported;
two-node masks are currently loop-invariant runtime i32 values (no general
constant-folding of arbitrary expressions). The compiler proves the full byte
span and direction of any overlapping views before widening and retains
source-order scalar fallback for bounds and value faults, insufficient trip
counts, and rejected dependences.

This is a **bounded 1- and 2-operation byte-buffer vectorizer**, not a complete
general SSA dependence-graph vectorizer; arbitrary nested loops, multiple
loads, floating-point, and all-width vector IR are still outstanding. The
verified ten-live-record worklist now reserves ten pointers rather than nine.
Release tests assert actual SSE2 instructions *and* compare scalar outputs.

```sh
sh tools/development/rebuild_r236_native.sh
./kru wide-build program.kru program.elf --baseline
./kru wide-build program.kru scalar.elf --scalar-loops
python3 tests/r236_native_byte_maps.py
python3 tests/r236_native_chain_maps.py
```

See `docs/R236-ENGINEERING-REPORT.md` and `compiler/machine/WIDE236.md`.

---

# Kru R235 — bounded SSA-informed native loop cost decisions

**Current working release: R235 (2026-11-16).** This release adds a verified
constant-bound SIMD exclusion and conservative spill-frame-aware scalar
unrolling, keeping the native assembly-only Linux x86-64 production toolchain.
It builds directly on R234; all prior commands and IR formats remain supported.

```sh
sh tools/development/rebuild_r235_native.sh
./kru wide-build input.kru output.elf --baseline
./kru wide-build input.kru speed.elf --aggressive-loops
./kru wide-build input.kru scalar.elf --scalar-loops
python3 tests/r235_cost_model.py
python3 benchmarks/r235/measure.py
python3 tests/r235_cpu_matrix.py  # reports SKIP if QEMU is absent
```

For tested short-constant buffer loops, skipping unreachable SSE2 code
reduces ELF size. The default scalar clone budget is 3072/1536/768 bytes
according to the allocated 0–15/16–63/64+ spill-frame slots; this is a
rough pressure signal, **not** a general SSA profitability or register
interference model. See `docs/R235-ENGINEERING-REPORT.md` and
`compiler/machine/WIDE235.md`. Kru is **not** a complete 1.0 compiler.

---

# Kru R234 — Native loop code-size policy and independent optimization controls

R234 extends R233's assembly-native x86-64 compiler with a **balanced** scalar
unrolling policy: at most 256 original machine-code bytes cloned per candidate,
3,072 cumulative clone bytes per function, and the existing 32-accepted-loop
cap. These limits are applied **after the actual body is emitted** so estimated
record counts cannot cause unchecked growth. A rejected candidate is advanced
past without suppressing independent eligible loops later in the function.
SSE2 byte fill/copy/reduction selection remains independently enabled.

For performance-sensitive applications, `--aggressive-loops` restores R233's
speed-first cloning policy and was verified to produce byte-for-byte identical
executables against the original R233 compiler for the measured workloads.
Additional controls allow independent optimization experiments:

```sh
sh tools/development/rebuild_r234_native.sh
./kru wide-build program.kru program.elf --baseline
./kru wide-build program.kru speed.elf --aggressive-loops
./kru wide-build program.kru simd-only.elf --no-unroll
./kru wide-build program.kru unroll-only.elf --no-vector
./kru wide-build program.kru scalar.elf --scalar-loops
python3 tests/r234_code_budget.py
python3 tests/r234_modes.py
python3 benchmarks/r234/measure.py  # timings, optional --old /path/to/R233/kru-wide180
```

`--scalar-loops` disables both loop transforms and remains a semantic
reference. The independent flags apply to loop transforms, not every other
compiler peephole. The generated native programs have no Python/C/LLVM runtime.

Read `docs/R234-ENGINEERING-REPORT.md` for differential verification,
measured results, verification limitations, and reproducibility. This is not
a whole-language vectorizer, a general loop profitability model, or Kru 1.0.

---

# Kru R233 — Bounded native loop scheduling and literal SIMD fills

R233 extends the freestanding Linux x86-64 assembly compiler from R232.
Large functions no longer lose **all** optimization when they cross the old
64-SIMD / 32-scalar-backedge gates: the backend scans eligible loops and
selects up to **64 independent SIMD prefixes** and **32 scalar clones** per
function, leaving additional loops in the verified scalar backend. The SIMD
proof table is packed into 2 KiB (previously 4 KiB).

**New:** byte fills such as `for i in 0..n { a[i]=113; }` now recognize a
verified in-loop literal and emit the same SSE2 fill prefix as the equivalent
loop-invariant variable form. Literal values outside `0..255`, empty/short
loops, trap ordering, and bounds failures retain checked scalar behavior.
No AVX CPU requirement, C runtime, LLVM, or interpreter was added.

```sh
sh tools/development/rebuild_r233_native.sh
./kru wide-build benchmarks/r233/under_cap_byte_loops.kru /tmp/kru-r233.elf --baseline
python3 tests/r233_native_capacity.py
python3 tests/r233_native_literals.py
sha256sum -c SHA256SUMS
```

Independent R232/R233 runtime comparisons and compile-time samples are in
`benchmarks/r233/`. See `docs/R233-ENGINEERING-REPORT.md` for limitations.
This remains a bounded optimizer, **not Kru 1.0 or a general SSA vectorizer**.

---

# Kru R232 — combined SIMD and scalar native optimizations

R232 upgrades the assembly-native x86-64 backend to schedule **independent**
SSE2 byte-buffer optimizations alongside scalar unrolling in the same function.
It increases conservative SIMD scheduling to 64 backedges and scalar unrolling
to 32 backedges; overlapping/nested or unsupported loops keep scalar fallbacks.
The native driver and backend keep the same on-disk binary footprint.

```sh
sh tools/development/rebuild_r232_native.sh
./kru wide-build benchmarks/r232/mixed_kernel.kru mixed-r232.elf --baseline
./kru wide-build benchmarks/r232/mixed_kernel.kru mixed-scalar.elf --scalar-loops
python3 tests/r232/native_mixed_optimizer.py
sha256sum -c SHA256SUMS
```

See `docs/R232-ENGINEERING-REPORT.md` for source changes, individual benchmark
samples and explicit scope/validation limitations. **Not a complete Kru 1.0.**

# Kru R231 multi-loop native optimization

R231 upgrades the assembly-only wide compiler so independent byte-buffer
fill/copy/sum loops in the same function can all be SIMD-optimized. It also
unrolls multiple eligible independent scalar loops rather than selecting just
one. Unsupported patterns retain verified scalar execution; the inherited
SSA, ownership, allocator and bootstrap gates remain in place.

```sh
./kru wide-build benchmarks/r231/three_byte_loops.kru triple.elf
./kru wide-build benchmarks/r231/three_byte_loops.kru plain.elf --scalar-loops
sh tools/development/rebuild_r231_native.sh
```

See `docs/R231-ENGINEERING-REPORT.md` for implementation, paired benchmark
results, correctness gates, footprint and remaining Kru 1.0 limitations.

# Kru R230 native loop optimization

The wide compiler automatically vectorizes checked byte-buffer sums, fills and
forward copies into SSE2, with a scalar tail. A bounded scalar pass unrolls
eligible innermost integer loops while keeping the original exit and trap
checks. Both passes run after verified Machine lowering and stay on baseline
x86-64 instructions.

```sh
./kru wide-build program.kru program.elf
./kru ssa-cfg-build program.kru strict.elf
./kru wide-build program.kru scalar.elf --scalar-loops
sh tools/development/rebuild_r230_native.sh
```

See `docs/R230-ENGINEERING-REPORT.md` for scope, measurements and reproduction.

# Kru R229 compiler performance

R229 builds SSA reaching definitions and verifies definite assignment at
basic-block boundaries. It also coalesces versions of the same mutable value
across PHIs and uses CPUID-dispatched SHA-256 in the native driver.

Run the release gates with `sh tools/development/rebuild_r229_native.sh`.
See `docs/R229-ENGINEERING-REPORT.md` for the paired benchmarks and reproduction steps.

# Kru R228 native wide HIR and SSA

Ordinary wide source builds now run typed HIR, verified value, effect and
memory SSA, SSA optimization, and CFG-aware Machine lowering. The backend
remains freestanding Linux x86-64 assembly. The explicit SSA build validates
its lowered packet and reports capacity failures. Automatic wide source builds
retry the previous backend if the inherited SSA or Machine capacity is reached.

```sh
./kru build example.kru example.elf
./kru emit-hir example.kru example.krhir
./kru emit-hir-ssa example.krhir example.krssa
./kru emit-ssa-machine example.krhir example.krmach
./kru ssa-cfg-build example.krhir example-ssa.elf
sh tools/development/rebuild_r228_native.sh
```

See `docs/R228-ENGINEERING-REPORT.md` for verification and scope and
`compiler/machine/WIDE228.md` for packet formats.

# R227 native SSA-to-Machine lowering

R227 adds `kru ssa-lower-build SOURCE|TYPED_IR OUTPUT.elf`: an opt-in native
SSA-def/use-driven Machine register rewrite for verified straight-line scalar
functions, with a second native correspondence proof. Branches, PHIs, loops,
calls, ownership, and unsupported effects still use the R226 verified backend.
The complete source HIR / general SSA backend is **not finished**. See
`docs/R227-ENGINEERING-REPORT.md` and `compiler/machine/WIDE227.md`.

# R226 — Typed SSA dominance and value-identity codegen (newest)

R226 keeps the R225 assembly-native compiler and adds **real per-use dominance checks, exact opcode/type provenance, and nonconstant SSA value-identity simplification**. Opt-in `ssa-effect-opt-build` uses the graph to optimize eligible integer operations, and `kru ssa-check` verifies an entire SSA graph without publishing an output. New tests and the pristine R225 comparison compiler are in `tests/r226`. See `compiler/machine/WIDE226.md` and `docs/R226-ENGINEERING-REPORT.md`. **Full language HIR/SSA and generalized SSA lowering remain incomplete.**

# Kru R225 — Effect-aware native SSA and verified SSA-guided codegen

R225 introduces a conservative, explicit effect-token chain across control-flow
joins in the native compiler's SSA graph. It represents the execution order of
potentially observable operations such as ownership release, buffer accesses,
foreign/kernel syscalls, file I/O, function calls, branches, and traps. It
uses a synthetic SSA value unrelated to user registers. A native verifier
checks the graph's per-instruction effect edges and PHI predecessor/type
semantics; an independent development oracle checks effect reachability.

The old `KRSSA223` value graph remains **byte-for-byte unchanged**. The opt-in
`KRSSA225` format adds root tokens, effect PHIs, and a reserved sequencing edge
(`0xfffffffe`). The combined optimizer path uses those checks before R224's
restricted, safe SSA constant propagation affects native code generation.

```sh
./kru emit-ir example.kru example.krmach
./kru emit-ssa-effects example.kru example.krssa
./kru ssa-effect-opt-build example.kru example.elf
./example.elf
sh tests/r225/native_effect_ssa.sh
sh tools/development/rebuild_r225_native.sh
```

This is still **not a complete typed source HIR, general SSA optimizer, or
full SSA-to-Machine backend**: source parsing still emits Machine IR, the
effect chain is intentionally conservative, and SSA lowering is limited to
supported scalar rewrites. See `compiler/machine/WIDE225.md` and
`docs/R225-ENGINEERING-REPORT.md` for precise limitations and results.

---

# Kru R224 — SSA-verified native optimization (opt-in)

R224 is the first release in which **verified SSA PHI values can change
emitted native code**. In addition to R223's SSA graph export and verification,
`kru ssa-opt-build` uses a native SSA predecessor/type proof and bounded
constant propagation across branches to rewrite safe scalar Machine IR before
ELF generation. The optimizer supports selected nontrapping integer operations
and conditional branches while leaving effects, ownership and ABI behavior
untouched. Default compilation and the earlier `ssa-build` remain compatible.

```sh
./kru emit-ssa example.kru example.krssa
./kru ssa-opt-build example.kru example.elf
./example.elf
sh tests/r224/native_ssa_codegen.sh
sh tools/development/rebuild_r224_native.sh
```

A complete self-contained R223 reference compiler is included for differential
tests. **This is real SSA-guided native code generation, not full-language HIR,
a general SSA-to-Machine lowerer or Kru 1.0.** See
`compiler/machine/WIDE224.md` and `docs/R224-ENGINEERING-REPORT.md`.

---

# Kru R223 — Native typed SSA graph, PHI merges and SSA-verified builds

R223 adds a sparse, **native assembly SSA value graph** to the existing wide
compiler. It resolves mutable virtual-register definitions across function CFGs,
constructs predecessor-labelled phi nodes (including loop-carried values),
and exports a deterministic `KRSSA223` binary artifact. It is a verified graph
over R222's fully typed Machine IR; the old wide ELF backend is still used.

```sh
./kru emit-ir program.kru program.krmach
./kru emit-ssa program.kru program.krssa
./kru ssa-build program.kru program.elf
./program.elf
sh tests/r223/native_typed_ssa.sh
sh tools/development/rebuild_r223_native.sh
```

The compiler and CLI are freestanding native assembly without a production
C, LLVM, Python or libc dependency. `ssa-build` gates the ordinary compiler
with SSA verification, but **does not lower SSA into native code** yet.
See `compiler/machine/WIDE223.md` for the byte format, analysis and limits,
and `docs/R223-ENGINEERING-REPORT.md` for the verified release status.

---

# Kru R222 — Native typed IR pipeline and stack-guard hardening

R222 adds **verified native typed Machine IR export/import**, `kru emit-ir`,
`kru wide-check`, direct `--emit-ir`/`--check` options, and **native page-stride
stack probing** for large function frames. It retains R221's post-optimizer
must-definition/typing proof, revocable owned buffers, mixed SysV XMM/GPR
ABI, CPU fallbacks, DWARF, and no-host-toolchain Kru code generation.

```sh
./kru emit-ir program.kru program.krmach
./kru wide-check program.krmach
./kru wide-build program.krmach program.elf
./program.elf
sh tools/development/rebuild_r222_native.sh
```

Tests: `tests/r222/native_ir_pipeline.sh` and
`tests/r222/native_stack_probes.sh`. Documentation:
`compiler/machine/WIDE222.md` and `docs/R222-ENGINEERING-REPORT.md`.
This is a working, tested x86-64 compiler upgrade, **not completed Kru 1.0**.
The full-language unified HIR/SSA/ownership/FFI/portable backend requirements
remain open.

---

# Kru R221 — Optimized CFG proof and fail-safe native executable publication

R221 adds a real second definite-assignment analysis over **surviving optimized control flow**, plus safer output ELF publication with caller-umask preservation and checked publication syscalls. Its assembly-native compiler continues to compile without C, Python, LLVM or libc; the independent test-only oracle uses Python.

**R221 is a tested architectural safety release, not a claim that full Kru 1.0 is finished.** For exact implementation, performance limits and remaining gates, see `docs/R221-ENGINEERING-REPORT.md`, `docs/R221-COMPLETION-GATES.md`, and `compiler/machine/WIDE221.md`.

---

# Kru R220 — Native allocation, optimized-IR auditing, robust console I/O

R220 is a tested continuation of R219, **not a declaration of complete Kru 1.0**.
The production compiler remains native Linux x86-64 assembly and direct system calls;
production compilation does not require C, Python, LLVM, libc, or QEMU.

This release updates **three independent subsystems**: the register allocator's
lifetime representation (2 KiB bitmaps per physical GPR instead of 16 KiB byte
maps), unconditional post-optimization type auditing for Machine IR, and EINTR
retries in generated console putc/puts/getc syscalls. The optimizer, SysV ABI,
shared revocable ownership and R219 checked FD calls are retained. See
`compiler/machine/WIDE220.md` and `docs/R220-ENGINEERING-REPORT.md`.

Build and run all inherited tests with:

```sh
sh tools/development/rebuild_r220_native.sh
```

# Kru R219 — Checked FD buffers, typed Machine IR, and native CLI parity

R219 continues from R218 with **two native buffer I/O operations** and a
**first-party CLI routing fix**, spanning source lowering, IR validation,
definite assignment, optimizer effects, stack/register lifetime tracking,
backend emission, driver bootstrap pins, and regressions.

- `readfd64(buffer,fd:i64,count:i64)->i64` and
  `writefd64(buffer,fd:i64,count:i64)->i64` accept revocable buffer owners or
  zero-copy views and directly invoke Linux `read/write` with checked bounds.
  They preserve partial transfers and raw `-errno`, safely retry `EINTR`, and
  do not expose an unverified buffer pointer.
- `kru build`, `check`, `unified-build` and `unified-check` now share the gated,
  verified wide fallback for wide-native functions. R218's `linux_syscall`
  incorrectly failed in normal `build/check`; this is fixed.
- **236 new checks**, full R218–R180 regression chain and fixed-point native
  bootstrap passed, with **40 byte-identical reference ELF comparisons**.

**Rebuild and test:** `sh tools/development/rebuild_r219_native.sh`.
Details: `compiler/machine/WIDE219.md`, `docs/R219-ENGINEERING-REPORT.md`.
Production compilation remains freestanding x86-64 assembly and syscalls;
no C, LLVM or Python runtime/toolchain is required. **Kru 1.0 is NOT
finished**: full-language SSA, unrestricted regalloc, static borrowing,
general FFI, full libm and additional CPU backends remain outstanding.

---

# Kru R218 — Multi-Track Native Compiler and CFG Correctness Upgrade

R218 continues directly from R217, changing the **source frontend, typed
Machine IR, effect/barrier analysis, register and lifetime tracking, and native
emitter** together:

* `sqrt64(f64)` uses existing baseline SSE2 `sqrtsd`, including hardware MXCSR
  rounding and floating-point exception behavior.
* Conservative adjacent **XMM0 reuse** for live f64 arithmetic and comparisons;
  no branches, dead producers or intervening operations may invalidate it.
* `linux_syscall(number:i64, up to 6 i64 args)->i64` uses the **real Linux
  x86-64 kernel ABI** with raw negative error codes and no libc. It is an
  **unsafe kernel primitive**, **not** general C foreign-function support.
* The **R187 branch-target peephole bug is fixed**, with a reproducible R217
  wrong result (3 instead of 95) and a permanent raw Machine regression.
* Strict staged-syscall raw Machine validation and a separate debug-only
  post-optimizer type audit. The original definite-assignment verifier remains.

**Verification:** 423 R218 checks in all four modes; the full R217–R180 native
regression chain and fixed-point bootstrap pass. Forty unchanged R217 source/mode
pairs generated byte-identical ELFs. The wide compiler grew from 70,352 to
74,448 bytes (1,365 more executable `.text` bytes; 4,096 added ELF file bytes
through alignment); a measured floating-point fixture shrank 696→691 bytes.

Build/reproduce: `sh tools/development/rebuild_r218_native.sh` and
`sh tests/r218/native_multitrack.sh`. See
`docs/R218-ENGINEERING-REPORT.md` and `compiler/machine/WIDE218.md`.

**R218 is a tested native compiler release, not a complete Kru 1.0.** Unified
full-language HIR/SSA, general regalloc/ownership/FFI, broad libm and non-x86
backends remain unfinished. The legacy `kru check` path still has a narrower
source frontend than `kru build` and `kru wide-build`.

---

# Kru R217 — Native Owned-Parameter Transfer and Lifetime Handoff

R217 continues **directly from R216** with an x86-64 assembly-only source
compiler change: `fn consume(own b:buffer)` requires the caller to pass
`moveown(local)`, revokes the caller's name at compile time, and schedules
callee cleanup of the transferred owner on all lexical exits. Buffers are
still passed using the existing System V scalar-handle ABI; no garbage
collector, libc, dynamic linker or external production dependency was added.

```kru
fn consume(own data:buffer)->i32 {
  ret data[0]; // data is automatically released before returning
}
fn main()->i32 {
  own data:buffer=buf64(1024);
  data[0]=75;
  ret consume(moveown(data));
}
```

The implementation also handles owned parameters forwarded to other owned
parameters or returned through `->own buffer`, and explicitly declared
`defer consume(moveown(...));` calls. This is a **restricted move/borrow
contract, not a complete static borrow checker**. Only direct, same-scope
moves are supported, with top-level function-owned parameters as a special
case. Complex conditional moves, cross-scope transfers, borrowing analysis,
FFI aliases and automatic ownership inference remain out of scope.

**Verification:** `sh tests/r217/native_owned_parameters.sh` and
`sh tools/development/rebuild_r217_native.sh` (full inherited regression
chain and bootstrap). See `docs/R217-ENGINEERING-REPORT.md`.

**Not Kru 1.0:** full-language HIR/SSA, unrestricted GPR/XMM allocation,
complete escape analysis, aggregate/extern FFI, IEEE/libm and non-x86 backends
are still unfinished.

---

# Kru R216 — CFG ownership returns, local moves and lexical blocks

R216 continues directly from the R215 native working kit. It adds a bounded
Machine-CFG all-path proof for `->own buffer` functions, allowing conditional
branches to return transferred owners without a redundant final return.
It also adds `own destination:buffer=moveown(source)` for same-scope owners,
compile-time moved-from name rejection, and standalone `{ ... }` lexical
blocks with deterministic cleanup. It retains the R215 SysV ABI and the
assembly/syscall-only native production toolchain.

**Rebuild:** `sh tools/development/rebuild_r216_native.sh`  
**Focused tests:** `sh tests/r216/native_cfg_owned_returns.sh`  
**Details and limitations:** `docs/R216-ENGINEERING-REPORT.md`.

**Not Kru 1.0:** full-language unified SSA, unrestricted GPR/XMM allocation,
full interprocedural ownership, general extern FFI, complete IEEE/libm and
non-x86 CPU backends remain unfinished.

---

# Kru R215 — Native Owned-Return Contracts and Cross-Function Reclamation

R215 continues from the verified R214 working kit, adding explicitly typed
ownership transfer between source functions. It remains a **working compiler
kit, not a completed Kru 1.0**.

```kru
fn make(n:i32)->own buffer {
  own b:buffer=buf(n);
  b[0]=73;
  ret moveown(b);
}
fn main()->i32 {
  own b:buffer=make(1024);
  ret b[0];
}
```

`->own buffer` promises a transferred owner; the named `own` declaration
specifies the release owner on scope exit. Compiler checks reject borrowed
and unproven owner sources; a post-cleanup liveness check traps on revocation.
The optimized and debug compilers preserve the same SysV ABI and Machine IR.

**Rebuild and validate:** `sh tools/development/rebuild_r215_native.sh`.
**Focused checks:** `sh tests/r215/native_owned_contract.sh`.
**Full change report:** `docs/R215-ENGINEERING-REPORT.md`.

The generalized compiler is **not finished**: full-language SSA, unrestricted
GPR/XMM allocation, static borrowing, aggregate/FFI ABI, libm, other CPU backends,
and cross-generation QEMU verification remain outstanding.

---

## Previous R214 working-kit documentation

# Kru R214 — Native Scoped Ownership, Deferred Calls and Allocation Correctness

R214 implements deterministic `defer` and `own` in the actual freestanding
assembly-native source compiler. It also fixes a pre-existing optimizer bug:
the third input of several buffer operations was missing from stack-lifetime
analysis, allowing an in-use argument to be overwritten in optimized builds.

```kru
fn set(a:buffer,x:i32)->i32 {a[0]=x;ret 0;}
fn main()->i32 {
    own a:buffer=buf64(128);
    defer set(a,42);
    ret 0;
}
```

- `own a:buffer=buf(...)` or `buf64(...)` deterministically releases on any
  lexical exit (including `ret`, `break`, `continue`).
- `defer releasebuf(buffer);` captures the handle when the defer is declared.
- `defer user_function(args...);` supports 0–16 typed parameters, including
  nested calls and mixed integer/floating-point SysV ABI arguments.
- LIFO cleanup is implemented with existing Machine `CALL` and `releasebuf`
  opcodes and does not add a garbage collector or another runtime.
- Optimized buffer indexed stores and other three-input operations now retain
  every live argument correctly during stack-slot coloring.

Reproduce: `sh tools/development/rebuild_r214_native.sh` or the focused
`sh tests/r214/native_lexical_cleanup.sh` suite. Read
`docs/R214-ENGINEERING-REPORT.md` and `compiler/machine/WIDE214.md` for the
verified results, exact syntax, ownership caveats and Kru 1.0 gaps.

**R214 is not Kru 1.0:** unified HIR/SSA, complete static ownership,
unrestricted GPR/XMM allocation, general aggregate/FFI ABIs, full IEEE
semantics, non-x86-64 backends and QEMU testing remain unfinished.

---

# Kru R213 — Revocable Native Buffer Ownership

R213 makes mmap-backed buffers **explicitly reclaimable without dangling
zero-copy views**. The new native `releasebuf(owner)` operation unmaps the
owner's data and revokes all copies/nested views, whose next access traps 101.
Both `buf` and `buf64` create stable tagged owners; new slices carry the
root revocation token across function calls. Metadata is packed into
24-byte records (170 per 4 KiB page) and intentionally remains valid until
process exit so stale handles cannot become valid again after mmap reuse.

The production compiler remains assembly-native, syscall-only, and x86-64-v1
compatible. Build and run the full inherited regression chain with
`sh tools/development/rebuild_r213_native.sh`, or the focused suite with
`sh tests/r213/native_buffer_ownership.sh`.

**Not completed Kru 1.0.** This is explicit runtime revocation, **not**
full-language SSA, static borrow checking, automatic reclamation, complete
GPR/XMM allocation, general FFI or additional ISA backends. See
`docs/R213-ENGINEERING-REPORT.md` for the exact tests, trade-offs and gaps.

---

# Kru R212 — Gain-Budgeted Native Priority Register Allocation

R212 modifies the **actual freestanding assembly-native** x86-64 backend to
remove the fixed 96-candidate hot-value gate in its existing scalar register
reuse pass. It replaces repeated score/interference table scans with a priority
heap, per-GPR lifetime occupancy, and a bounded diminishing-returns stop rule.
Backward-edge closure, fail-closed fallback, SysV ABI, debugger behavior and
v1 instruction baseline are preserved. The inherited native regression chain
and R212 differential correctness tests pass. See `compiler/machine/WIDE212.md`,
`docs/R212-ENGINEERING-REPORT.md`, and
`tests/r212/native_priority_allocator.sh`.

Build the **native assembly** compiler and run all tests with:
`sh tools/development/rebuild_r212_native.sh`.

**Not finished Kru 1.0.** Full-language HIR/SSA, general GPR/XMM allocation,
owner-aware buffer reclamation, aggregate/extern FFI, complete IEEE and
other architecture/OS backends still require substantive engineering.

---

# Kru R211 — Width-Adaptive Native Verifier and CFG Worklists

R211 upgrades the actual assembly-native compiler's analysis pipeline: row
storage scales with **tracked values**, not its maximum possible value ID,
and both reachability and must-defined analysis use bounded CFG worklists.
The complete inherited native regression chain and compiler bootstrap pass.
The new focused test includes R210-generated binary identity checks.

Run `sh tools/development/rebuild_r211_native.sh`, or see
`compiler/machine/WIDE211.md`, `docs/R211-ENGINEERING-REPORT.md` and
`tests/r211/native_worklist_verifier.sh` for executable evidence.

**This is not a finished Kru 1.0:** SSA/HIR unification, unrestricted register
allocation, safe reclamation, general aggregate/foreign ABI, complete IEEE
semantics and additional CPU backends remain unfinished.

---

# Kru R210 — Enlarged Native Source and Verified Value Space

R210 expands the assembly-native wide source backend from **4,095 to 16,383
records per function** and from **8,192 to 16,384 unique tracked values**.
It resizes verifier, pruning, loop, bucket-sort, frame, and DWARF source-line
tables consistently and allocates the large definite-assignment IN/OUT
matrices only as needed via Linux mmap. This eliminates a genuine out-of-bounds
write in the pre-R210 R199 interval bucket table when accepting larger input.

Run `sh tools/development/rebuild_r210_native.sh`, or run the focused tests:
`sh tests/r210/native_scaling.sh`. See `docs/R210-ENGINEERING-REPORT.md` and
`compiler/machine/WIDE210.md` for limitations and measured resource behavior.

This is an architectural capacity and memory-resource improvement, **not**
a completed HIR/SSA, ownership-safe reclamation, general FFI, or CPU-portability
implementation. Production compilation remains assembly-native and freestanding.

---

# Kru R209 — Experimental Native Working Kit

R209 adds actual, ABI-checked x86-64 native tail-call lowering for direct
CALL+RET patterns, including mixed GPR/XMM and bounded reuse of incoming stack
arguments. It passed 96 focused tests, the inherited R208..R180 regression
chain, and native bootstrap. For exact semantics and limitations, see
`docs/R209-ENGINEERING-REPORT.md` and `compiler/machine/WIDE209.md`.

**Not a finished general-purpose/self-hosting compiler.** Preserve the rest of
this historical kit as inherited development material.

---

# Kru R208 — IEEE successor/total order, native MXCSR control and leading-zero counts

**R208 is a tested extension of the complete R207 assembly-native compiler, not a completed general-purpose compiler.** It adds `nextup64`, `nextdown64`, `totalorder64`, `isnormal64`, `issubnormal64`, `iszero64`, `clz32`, `clz64`, and four live IEEE/MXCSR environment operations (`fpgetround`, `fpsetround`, `fpflags`, `fpclearflags`). These run inside generated Linux x86-64 native ELFs, with exact typed Machine validation, definite assignment, optimization integration, and baseline-ISA emissions. Invalid MXCSR rounding selectors trap with status 101.

The new native regressions include differential IEEE bit patterns, 32-/64-bit CLZ edge cases, IEEE rounding-sensitive arithmetic, divide-by-zero status flags, malformed source/Machine rejection, and the complete inherited R207–R180 checks. Production compilation needs no C, Python, LLVM, libc or external linker invocation; development rebuild and integrity tools remain separate.

See [R208 engineering report](docs/R208-ENGINEERING-REPORT.md), [Machine protocol](compiler/machine/WIDE208.md), and [test suite](tests/r208/native_ieee_fenv_clz.sh). Run `sh tools/development/rebuild_r208_native.sh` from any directory.

**Still outstanding:** unified complete HIR/SSA, unrestricted GPR/XMM allocation, ownership-checked freeing, aggregate/extern FFI ABI, all IEEE/transcendental/fenv semantics and non-x86 targets. QEMU emulation is not certified.

---

# Kru R207 — Exact binary64 bit semantics, native folding and resilient buffer I/O

Built on the complete R206 native working kit. Adds six freestanding IEEE-754
binary64 operations (`isnan64`, `isinf64`, `isfinite64`, `signbit64`, `abs64`,
`copysign64`), exact integer-bit constant evaluation and conservative pure
CSE/DVE integration, plus EINTR retry in **generated** 32-/64-bit buffer I/O.

See [the R207 engineering report](docs/R207-ENGINEERING-REPORT.md),
[Machine opcode specification](compiler/machine/WIDE207.md) and
[executable R207 tests](tests/r207/native_ieee_optimizer_and_eintr.sh).
Rebuild with `sh tools/development/rebuild_r207_native.sh`. Production
compilation remains assembly-native with no C/Python/LLVM dependency.

**Scope:** verified incremental compiler upgrade, **not** completion of the
unified HIR/SSA, unrestricted register allocation, safe automatic reclamation,
aggregate/FFI ABI, full IEEE-754 environment, QEMU or other CPU targets.

---

# Kru R206 — Scoped debugger variables, CFI and compact SysV calls

R206 builds **directly on R205** and adds assembly-native source-local DWARF
lexical scopes with stable frame-relative locations, non-loadable `.debug_frame`
CIE/FDE unwind records for early returns, smaller outgoing stack argument
encodings, and retries for interrupted native compiler I/O. All four
optimized/debug and baseline/standard combinations have a focused regression
gate. The native compiler and CLI have been rebuilt from the modified assembly.

See the [R206 engineering report](docs/R206-ENGINEERING-REPORT.md) and
[the new regression suite](tests/r206/native_lexical_unwind_and_compact_calls.sh).
Rebuild and verify: `sh tools/development/rebuild_r206_native.sh`.

**Status:** tested incremental release, **not a completed general-purpose
compiler**. Broad HIR/SSA, general ABI/FFI, ownership, other backends and
QEMU cross-generation validation remain outside this release.

---

# Kru R205 — Native SysV f64 call ABI and debugger parameter locations

R205 updates two substantial compiler subsystems together. Native typed
functions now use the System V x86-64 scalar ABI for mixed `f64` and integer
parameters: separate XMM/GPR register banks, correctly ordered overflow
stack arguments, and XMM0 floating returns. Opt-in `--debug` now describes
actual stable RBP-relative parameter locations with DWARF2 expressions,
not just parameter names and types. Debug frames sacrifice some optimization
to retain truthful parameter locations. Production compilation remains
assembly-native, without C, LLVM or Python.

See [R205 engineering report](docs/R205-ENGINEERING-REPORT.md),
[ABI format](compiler/machine/WIDE205.md), and
[R205 ABI regression suite](tests/r205/sysv_float_and_dwarf_locations.sh).

**Status:** verified incremental native compiler upgrade, **not a finished
generalized language compiler**. Unified full-language SSA, aggregate/FFI
linking, ownership-aware reclamation, unrestricted register allocation, and
other CPU backends remain incomplete.

---

# Kru R204 — Process-wide CPU cache and source-named DWARF (experimental)

R204 continues directly from R203 and upgrades the native compiler in two
related subsystems. Feature-gated x86-64 POPCNT/BMI1 operations now use a
**process-initialized** CPU feature cache in an anonymous, non-executable
RW ELF load segment, rather than invoking CPUID in every callee and recursive
call. No additional file payload is needed for that cache. The source-to-DWARF
path also preserves original function parameter names (up to 127 bytes)
without trusting overwritten source buffers. Raw typed Machine packets keep
the `arg_N` fallback. Regular and forced-baseline builds without feature ops
are unchanged.

See [the R204 report](docs/R204-ENGINEERING-REPORT.md),
[Machine details](compiler/machine/WIDE204.md), and
[the integrated regression suite](tests/r204/native_integrated.sh).

**Scope:** This remains a Linux x86-64 native compiler working kit, **not** a
complete generalized compiler. Full-language SSA, aggregate/FFI ABIs,
provenance-aware ownership, complete numeric semantics, source variable
locations, and non-x86 targets are still unimplemented. QEMU cross-generation
execution has not been verified.

---

# Kru R203 — Native CPU dispatch and DWARF types (experimental)

R203 advances **two native compiler subsystems together**, extending the
R202 working kit. It adds typed `popcnt32`, `popcnt64`, `ctz32` and `ctz64`
with portable x86-64 baseline implementations, runtime POPCNT/BMI1 checks,
and an opt-in `--baseline` build flag. It expands R202's DWARF debug
information with a typed scalar/buffer graph, function returns and formal
parameter records. The production path remains assembly-native.

See [R203 report](docs/R203-ENGINEERING-REPORT.md),
[Machine ABI and CPU dispatch](compiler/machine/WIDE203.md), and
[regression tests](tests/r203/native_cpu_dispatch.sh).

**Important:** This is not a complete full-language SSA compiler, general
ABI/ownership implementation or verified cross-CPU backend. Its CPU-specific
selection applies to four bit operations only. QEMU compatibility remains
unverified.

---

# Kru R202 — Native DWARF symbol/line debugging and unsigned f64 conversions (experimental)

R202 extends the assembly-native wide compiler with opt-in ELF64 ".symtab" and
DWARF v2 compilation-unit, function and source-line information via
`./kru wide-build SOURCE.kru OUT.elf --debug`. It adds checked native
`float64u64(u64)` and `truncu64(f64)` operations, the unary optimizer use fix,
and deterministic SSE2-vs-x87 rounding tests. See
[the R202 engineering report](docs/R202-ENGINEERING-REPORT.md),
[Machine extensions](compiler/machine/WIDE202.md), and
[the new test suite](tests/r202/debug_and_unsigned.sh). The inherited native
regressions and bootstrap pass.

R202 is **not yet a completed generalized compiler**: full-language SSA,
ownership-safe reclamation, general aggregate/FFI ABI, general register
allocation, full DWARF variables, and CPU multiversioning remain unfinished.

---

# Kru R201 — Coordinated native optimizer and floating conversion update (experimental)

R201 changes the **native optimizer, typed Machine verifier, source frontend,
SSE2 emitter, and differential tests together**. Whole-function immutable
integer facts can now cross verified branch joins and loop backedges without
changing 16-bit virtual Machine IDs. It also adds `float64i64(i64)` and
checked `trunci64(f64)`, with NaN/out-of-range exit-101 traps. New tests:
235 focused checks, plus the inherited compiler, memory, optimizer, and
bootstrap gates. See [R201 engineering report](docs/R201-ENGINEERING-REPORT.md),
[Machine protocol update](compiler/machine/WIDE201.md) and
[R201 native suites](tests/r201/README.md).

**R201 is not a finished generalized compiler.** Wide HIR/SSA unification,
full register allocation, ownership and reclamation, aggregate/FFI ABIs,
DWARF, CPU multiversioning and ARM targets still need implementation.

---

# Kru R200 — Verified native unsigned strength reduction (experimental)

R200 adds an assembly-native typed strength-reduction path for constant power-of-two u32/u64 division and remainder; proven zero denominators retain exit-101 trapping, and 32-bit addition/subtraction identities are expanded. The native compiler and public CLI, inherited libraries, and prior backend work are retained. This does not finish unified HIR/SSA, ownership, full ABIs, debug symbols, or cross-architecture support. See [engineering report](docs/R200-ENGINEERING-REPORT.md), [backend design](compiler/machine/WIDE200.md), and [differential suite](tests/r200/native_strength_and_safety.sh).

---

# Kru R199 — integrated native register, frame and codegen release (experimental)

This release advances three interacting compiler subsystems in the **same
verified native build**: (1) two additional caller-saved x86-64 registers
R10/R11 for rigorously proven call-free and syscall-free integer leaf
functions, alongside RBX/R14/R15; (2) stable linear-time ordering of
loop-closed stack-frame intervals before physical frame coloring; and
(3) compact frame prologues and RBP-relative memory instructions with
redundant full-width move-store avoidance. The native source/compiler,
libraries, memory operations and earlier regressions are retained.

See [R199 engineering report](docs/R199-ENGINEERING-REPORT.md),
[implementation contract](compiler/machine/WIDE199.md), and
[R199 combined native tests](tests/r199/integrated_backend.sh).
**This is not a finished unified HIR/SSA or generalized compiler.**

---

# Kru R198 — coordinated native optimizer and codegen release (experimental)

This release implements four compiler tracks in **one tested native build**:
CFG jump-chain threading, four-way versioned basic-block CSE, additional safe
integer algebraic identities, and compact baseline x86-64 constant encodings.
The rest of the native compiler, library catalog and earlier regression suites
are preserved. Production compilation uses the native `kru` / `kru-wide180`
binaries; no C, LLVM or Python backend is involved. This is **not a finished
unified generalized compiler**.

See [R198 engineering report](docs/R198-ENGINEERING-REPORT.md),
[algorithm contract](compiler/machine/WIDE198.md), and
[combined regression suite](tests/r198/multi_pass_native.sh).

---

# Kru R197 — native verified basic-block CSE (experimental)

R197 advances the assembly-native optimizing backend with per-virtual-value, definition-versioned common-subexpression elimination for safe integer arithmetic, bitwise, rotation and comparison expressions. Commutative forms share cache entries; branch targets, jumps and calls form conservative barriers. The pass runs between typed constant propagation and existing dead-value pruning, before the R194–R196 stack/register allocator. It is written in native x86-64 assembly with no Python/C/LLVM production compiler dependency. This is a bounded **local** optimizer, not global SSA or a finished general-purpose compiler.

See [R197 engineering report](docs/R197-ENGINEERING-REPORT.md), [algorithm contract](compiler/machine/WIDE197.md), and `tests/r197/native_block_cse.sh`.

---

# Kru R196 — conservative value-level register reuse (experimental)

R196 extends the assembly-native R195 allocator: the native backend now reuses RBX/R14/R15 across proven nonoverlapping **virtual-value** lifetimes while preserving R195 register selections and compact spills. R196 is an incremental backend release, **not** a completed compiler. See [R196 engineering report](docs/R196-ENGINEERING-REPORT.md) and [native algorithm contract](compiler/machine/WIDE196.md).

# Kru R194 — native lifetime-based frame allocation (experimental)

The existing verified typed Machine backend now applies a bounded native
stack-slot coloring pass after optimizer/pruner verification. It closes
lifetime intervals over backward edges to retain loop-carried values while
reusing dead frame space. No production compiler step invokes Python, C,
LLVM or GNU as/ld. It does **not** provide CPU GPR allocation, completed
SSA, aggregate ABI, ownership or cross-architecture binary support.

Build/reproduction: [R194 engineering report](docs/R194-ENGINEERING-REPORT.md),
[algorithm contract](compiler/machine/WIDE194.md).

# Kru R193 — native 64-bit buffers (experimental)

R193 extends the R192 assembly-native compiler with full signed-i64 buffer
extents and checked 64-bit indexing, slicing, fill/copy and stdin/stdout.
Ordinary `build`/`fast-build` uses the existing native automatic fallback.
The R192 pooled zero-copy views remain. The new 5 GiB sparse regression
passed here; TB-size allocation/execution and QEMU cross-generation runs
have not been verified. **This remains an experimental compiler**, not a
finished generalized compiler with unified SSA, ownership, complete ABIs,
debug symbols or automatic ISA multiversioning.

Usage and verification: [R193 report](docs/R193-ENGINEERING-REPORT.md),
[native API specification](compiler/machine/WIDE193.md).

# Kru R192 Experimental Working Kit

**New since R191:** view descriptors use checked 4 KiB native slabs (256 views per slab) instead of one `mmap` per view, and the native wide source compiler reports approximate line/column locations for rejected source. R191's zero-copy views and overlap-safe `copybuf` remain intact. The full unified compiler, ownership system and universal optimizer are not finished. See [docs/R192-ENGINEERING-REPORT.md](docs/R192-ENGINEERING-REPORT.md) for source, measurements, tests and caveats.

## Historical notes

# Kru R191 — Native buffer views (experimental)

Use `./kru build`, `./kru fast-build`, or `./kru wide-build`. New `subbuf(parent, offset, count)` creates a checked zero-copy view; `copybuf` now handles overlapping views like `memmove`. See [the R191 engineering report](docs/R191-ENGINEERING-REPORT.md) for limitations and tests. **Not the full generalized compiler.**

# Kru R189 experimental — bounded source memory and IEEE-754 f64 subset

The current release adds independently typed byte buffers and binary64 source arithmetic through the assembly-native wide compiler. See [R189 engineering report](docs/R189-ENGINEERING-REPORT.md) and the R189 section near the end of this historical cumulative README. The source backend still does not cover every Kru construct; neither wide SSA unification nor general pointers, structures, automatic multiversioning or DWARF debugging is complete.

---

# Kru R188 experimental — true narrow integers and native stdin

R188 extends the **assembly-native wide source compiler**, used automatically
by ordinary `build` and `fast-build` when the legacy frontend rejects a new
type or builtin. It introduces distinct `u8`, `u16`, `i8`, and `i16` type tags
through signature parsing, 16-argument calls, Machine validation, and
baseline x86-64 emission. Results are normalized to their declared width
at every write, including mutable variables and incoming parameters.
Arithmetic wraps to the declared integer width; shift counts at least that
width and signed minimum divided by -1 trap with exit 101. Invalid literal
ranges and mixed-type arguments are rejected. The optimizer conservatively
avoids folding narrow-value definitions until its constant-evaluation model
has independent width-aware validation; existing dead-code removal remains.

The `getc()` expression now reads one byte from Linux stdin with no libc,
returning 0–255, -1 at EOF, and negative Linux errno values on errors.
It is marked as an observable effect and preserved by the optimizer even
when its result is unused. Paired with `putc(i32)`, it allows freestanding
binary-safe streaming programs. The source compiler is still a *subset* of
the full Kru language: this release **does not** provide arrays, general
pointers, aggregate ABIs, source f64, wide SSA unification or general CPU
multiversioning. The compatibility target remains Linux x86-64-v1; QEMU
cross-generation execution has not been verified in this environment.

New gates: `tests/r188/native_narrow_types.sh` (88 successful assertions),
`tests/r188/qemu_narrow_matrix.sh` (requires an actual QEMU installation),
inherited compiler and CPU-dispatch suites, bootstrap, integrity pins and
release manifest.
See `docs/R188-ENGINEERING-REPORT.md` and `compiler/machine/WIDE188.md`.

# Kru R187 experimental — native source output, short-circuit logic and u32 completion

**New assembly-native source capabilities:** `putc(i32);`, `puts("static UTF-8 bytes");`, `true`/`false`, `bool` as an i32 ABI alias, unary `!`, short-circuit `&&` and `||`, native unsigned `u32` `/`, `%`, and logical `>>`. Byte output traps at values outside 0–255; shifts and division preserve checked traps. Source strings support `\n`, `\r`, `\t`, `\0`, `\\`, `\"` escapes and plain UTF-8 bytes. String data is stored once in a bounded immutable `KRMSTR87` trailer and emitted as an RX literal pool, referenced through a checked x86-64 RIP-relative relocation. `puts` uses a single `write` syscall; it reports the raw write result and does not guarantee retry on partial writes.

**Native code generation improvement:** immediately consumed straight-line results can stay in `RAX` rather than being reloaded from frame slots. It is disabled at CFG targets and after control transfers. A dynamic 300-operation loop compiled from 7,363 bytes (R186) to 5,256 bytes (R187), with equal return values. A 12-byte text fixture used 365 bytes with `puts` against 1,138 bytes with 12 `putc` calls. These are specific code-size observations, not general speed claims.

The `build`/`fast-build` source commands still prefer the original optimizing compiler. When it rejects a supported wide-source extension (diagnostic about capacity, unsupported type, undefined name or syntax), a hash-pinned assembly-native wide compiler is retried. Failed retries suppress their own diagnostic and preserve the original error and existing output. Ordinary successful builds keep their original path. No Python, C, LLVM or external assembler/linker is required for production compilation.

**Unfinished:** unified *full-language* wide SSA/HIR, source pointers/arrays, general aggregate ABI, first-class native floating-point, unrestricted strings/heap, automatic general SIMD generation and CPU multiversioning, section/symbol/line debugging, and real QEMU CPU-model coverage. The present `bool` is an i32 ABI alias rather than a separate strict boolean Machine type. Linux x86-64-v1 is the intended baseline; no 32-bit x86, Windows, ARM or non-Linux support is claimed. See `docs/R187-ENGINEERING-REPORT.md`, `compiler/machine/WIDE187.md` and the new R187 test suites.

---

# Kru R186 experimental — native wide-source integer/conditional expansion

R186 extends the **assembly-native** wide source frontend with exact-range 32/64-bit decimal literals (including signed minima and `UINT64_MAX`), `else if`, `!=`, `<=`, `>=`, and properly unsigned `u32` comparisons. The new `u32` compare is Machine opcode 37 with typed verification, code generation, native constant folding, and dead-value handling. No Python/C/LLVM/external assembler or linker is required in the production compilation path. All inherited wide source and optimizer suites tested locally remain passing.

**Not finished:** general wide typed SSA/HIR, first-class source memory, aggregate ABIs, pointers, arrays, floating types, full CPU multiversioning, or QEMU emulation certification. Normal `build`/`fast-build` still use the legacy optimizer first and only fall back to the wide native backend for its exact capacity failure. This release is an actual feature and correctness improvement, not completion of the generalized compiler. See `docs/R186-ENGINEERING-REPORT.md` and `tests/r186_native_wide_source.sh`.

---

# Kru R185 experimental — native multi-function wide source

The verified **assembly-native** source-to-wide compiler now supports multiple functions, typed scalar arguments/returns, forward calls, mutual recursion and up to 16 integer parameters. A 320-operation helper function that R184 could not compile through automatic fallback now executes correctly through ordinary `fast-build`. The existing optimizing narrow compiler is still preferred for programs that fit its value-ID ceiling; the native wide compiler is activated only by its precise capacity failure, or explicitly with `wide-build`.

No Python, C, LLVM, host assembler/linker or other translator is invoked by the production compiler. The released backend reuses Kru's existing typed wide Machine format, native optimizer, verifier, ELF emission and hash-pinned executable. Its generated programs remain Linux x86-64 baseline compatible by design; CPU-emulator tests are **not yet executed** in this environment. New regressions: `tests/r185/native_multifunction.sh`. Details: `docs/R185-ENGINEERING-REPORT.md` and `compiler/machine/WIDE185.md`.

**Not complete:** the full narrow typed HIR/SSA pipeline is still not wide, and the wide source frontend remains a subset. Aggregates, source arrays/pointers/I/O, all source types, and general target-aware multiversioning are still unfinished.

---

# Kru R184 experimental — transparent native wide-register fallback

Ordinary `build`, `fast-build`, `run`, `fast-run`, and `check` now retry through the **assembly-native** wide optimizing compiler when and only when the existing typed compiler reports its exact 254-register capacity diagnostic. There is no Python, C, LLVM, external assembler or linker in either production compilation path. The normal optimizing path stays preferred and produces its original executable bytes; wide retry is reserved for supported scalar programs that exceed the narrow representation.

The native driver captures a stage diagnostic in an anonymous file, launches the independent SHA-pinned wide backend only on capacity errors, and atomically publishes output after verification. Invalid syntax, unsupported wide-source constructs, source-output aliases and failed compilation do not overwrite a pre-existing executable. `run` preserves program exit-status reporting; `check` does not publish an executable. Regression gate: `./tests/r184/automatic_wide_fallback.sh`.

**Not complete:** this does not make the typed HIR/SSA wire format wide; source requiring the older compiler's broader features may still fail above 254 values. The wide frontend supports its documented scalar subset and retains the 4,095-record and 8,192-value-verifier limits. QEMU CPU-model verification, first-class source memory/aggregates, and whole-language target multiversioning remain unfinished. See `docs/R184-ENGINEERING-REPORT.md` for the exact scope.

---

# Kru R183 experimental — wide-source correction and capacity expansion

This release repairs local-register aliasing in the native wide source compiler, expands the verified per-function Machine-record budget from 511 to 4,095, uses sparse predecessor lists, and adds native lowering for `for` ranges, checked division/remainder/shifts, bitwise operators, BOMs and nested comments. All new source operations feed the existing automatic typed wide optimizer. `build`/`fast-build` remain on the established narrow SSA pipeline, and general whole-language wide compilation and automatic ISA multiversioning are **not finished**.

Run `./tests/r183/native_source_growth.sh` and see `docs/R183-ENGINEERING-REPORT.md` and `compiler/machine/WIDE183.md` for reproducible gates and exact limits.

---

# Kru R182 experimental — automatic native optimization for wide source and Machine IR

`./kru wide-build program.kru program.elf` now automatically applies an
**assembly-native, typed wide-register optimizer** to the documented R180
scalar source subset. The same automatic passes apply to valid `KRMAC178`
wide-Machine packets. They provide safe integer constant folding, algebraic
simplification, constant-branch specialization, CFG reachability, and
trap-aware dead-value removal. Every input passes full native definite-
assignment verification **before** a single original value can be pruned.
The native wide backend also fixes a checked-shift emission bug; invalid shift
counts now trap with status 101 instead of silently wrapping.

**Scope limitation:** This is not automatic target multiversioning for all
Kru source. Normal `build`/`fast-build` keep their existing narrow optimizing
pipeline, which remains unchanged. `wide-build` still accepts the documented
single-function scalar source subset; general source arrays, pointers,
multifunction compilation and native CPU-specific source cloning remain
unfinished. R181's CPU-adaptive optional kernels are preserved, with no
unnecessary SIMD code linked into ordinary executables. QEMU execution has
not been verified in this environment.

Run `./tests/r182/native_optimizer.sh` (267 focused checks), inherited R180
source/wide regressions, and `./tests/r181/native_check.sh`. Read
`docs/R182-ENGINEERING-REPORT.md`, `compiler/machine/WIDE182.md`, and
`docs/evidence/r182/` for implementation, verification, runtime boundary,
performance records and actual limitations.

---

# Kru R181 experimental — native source-to-wide compilation + CPU-adaptive runtime

**New capability:** `./kru wide-build input.kru output.elf` compiles a restricted native `.kru` scalar program directly into executable x86-64 machine code with 16-bit virtual-register IDs. It uses handwritten assembly (`compiler/machine/wide180_source.S` and `wide179.S`) and no Python, C, LLVM, runtime linker/assembler, or interpreter on the compilation path.

Tests include a source program with **255 simultaneously live values** and another with **301 distinct value identities**; both compile and execute correctly. `wide-build input.wmach output.elf` continues to compile the existing R179 wide Machine format. The native scalar compiler remains opt-in; **ordinary `build`/`fast-build` still use the optimizing narrow SSA pipeline and retain its limits**. The new frontend supports a documented single-function scalar subset, not all of Kru's language features. See `docs/R180-ENGINEERING-REPORT.md` and `compiler/machine/WIDE180.md`.

Run `./tests/r180/native_source_wide.sh` and `./tests/r180/differential_scalar.sh` (120 oracle-backed comparisons). Optional QEMU CPU compatibility test: `./tests/r180/qemu_cpu_matrix.sh` (requires `qemu-x86_64`; was **not executed** in the release sandbox because QEMU was unavailable). The baseline target is x86-64-v1 Linux, including SSE2; this does not claim compatibility with 32-bit or non-Linux systems, or verify every optional math kernel's CPU dispatch.

---

# Kru R179 experimental — native wide Machine backend

**New native command:** `./kru wide-build input.wmach output.elf` compiles a
versioned 16-bit virtual-register Machine program to Linux x86-64 directly in
first-party assembly and machine code. It handles greater than 254 live values,
SysV scalar calls with up to 16 arguments, joins, loops, checked operations
and selected SSE2 bit-carrier math without Python, C, LLVM, or an external
assembler/linker **at runtime**. The 13,024-byte backend is SHA-256-pinned in
the native CLI. Read `docs/R179-ENGINEERING-REPORT.md` and
`compiler/machine/WIDE179.md`, and use the pure-assembly tests in `tests/r179/`.

**Critical limitation:** standard `.kru` source compilation still uses the old
narrow HIR/SSA stages. The full source-to-native wide-value migration is **not
finished**. The historical R178 Python bridge remains archived as research,
but the R179 `wide-build` path never invokes it.

---

# Kru R178 — wide-register Machine bridge (production compiler retained)

R178 introduces a **versioned 16-bit-register Machine IR format** and a
**working optional translator** into the existing first-party native emitter.
A 480-distinct-register function compiles and executes using recycled narrow
registers; 254 simultaneously live values are accepted, and the incompatible
255-live case fails clearly. The new path also supports bounded joins, loops,
64-bit scalar operations, and canonical 16-argument calls. It reuses existing
Machine semantics and checks rather than adding a new production backend.

Run `python3 tests/r178/wide_registers.py`,
`python3 tests/r178/cli_and_boundaries.py`, and
`python3 tests/r178/fuzz_wide.py`. Use
`python3 tools/development/wide_machine178.py IN.wmach OUT.elf --build` to
emit a runnable ELF. See `compiler/machine/WIDE178.md` and
`docs/R178-ENGINEERING-REPORT.md` for the precise wire format and boundaries.

**Scope:** This is a Python-based development bridge, **not** a removal of the
`./kru build` source-level 254-register limit. Production CLI, fused images,
and first-party stages are unchanged from R177/R175. No Python is invoked in
ordinary builds and no compiler size, startup or build-latency cost is added.

---

# Kru R177 — physical-transfer verification (R175 production compiler retained)

R177 adds a separate, development-only x86-64 physical-location execution
checker for the actual native ELFs emitted by Kru. It checks stack-spill loads
and writes, preserved registers, call alignment and return-stack balance, and
compares the result to R176's independent virtual-register interpreter **and**
a real Linux execution. An optional bounded JSONL trace exposes executed
register changes and stack transfers. The regression suite includes deliberate
machine-code mutations and integer trap checks. No production compiler or
runtime binaries changed, so `./kru version` still reports R175.

Quick checks: `python3 tests/r177/physical_transfers.py` and
`python3 tests/r177/source_physical.py`; to inspect a native executable run
`python3 tools/development/verify_physical177.py /path/to/output.elf`.
For the limitations and full verification record see
`docs/R177-ENGINEERING-REPORT.md`. This is **not** the promised wide SSA ID
migration or a removal of the 254-register ceiling.

---

# Kru R176 — verifier expansion (R175 native compiler retained)

R176 introduces a developer-side independent Machine IR semantic oracle and
negative-test gate. It does **not** modify production compiler binaries, expand
the 254-register/511-record format, or claim new source-language capabilities.
The CLI still reports R175, correctly identifying the unchanged native executable.

Run `python3 tests/r176/semantic_oracle.py` and
`python3 tests/r176/source_differential.py` to check emitted native code against
the independent bounded interpreter, including 220-live-register spill pressure,
16-argument calls, CFG joins/loops, 64-bit arithmetic, and deliberate mutations.
`./kru verify` and `./kru native-bootstrap` still audit the native images.
See `docs/R176-ENGINEERING-REPORT.md` for limits, independent evidence, and the next
versioned wide-register migration gate.

---

# Kru R175 experimental working kit

R175 fixes a real R174 canonical SSA replay defect: the R82 pre-optimization
CFG's reachable bits and predecessor edges were retained after constant-branch
rewriting. The production SSA stage now clears and reconstructs those sets
before canonical SSA construction. A reproducible constant-branch case that
previously failed `ssa-machine` now verifies and reproduces the same native
executable as `build` and `fast-build`.

The existing bounded scalar constant-folding pass also handles small, provably
full-width `i64`/`u64` additions, subtractions and comparisons (`==`, signed
`<`, unsigned `<`) using a separate 256-byte full-word validity map. **Only
result values representable without changing the immediate's sign-extension
semantics are materialized**. Unproved values and all trap-capable operations
remain unchanged. This is not a new IR format or a removal of the 254-register
limit.

Checks: `python3 tests/r175/wide_fold_replay.py` and
`python3 tests/r174/optimization.py`. Reproduce local warm paired measurements:
`python3 tests/r175/bench_paired.py --baseline /path/to/R174-extracted`.
See `docs/R175-ENGINEERING-REPORT.md` for verification and outstanding work.

---

# Kru R174 experimental working kit

R174 adds two production optimizer transformations in the native typed-HIR ->
SSA stage, sharing a lightweight local fact table: **basic-block constant
propagation/folding** for safe 32-bit modular operations and comparisons, and
**constant-branch specialization**. Results go through the existing typed SSA,
CFG/dominance, Machine and ELF validation. No new IR opcode, register, runtime
module, build dependency or optimization framework is required. Trapping
operations are never folded or removed. Multiplication folding explicitly
rejects unproved full-width cases; values whose top bit would change raw
materialization are kept as operations.

Regression: `python3 tests/r174/optimization.py`. Development benchmarking:
`python3 tests/r174/bench_paired.py --baseline /path/to/extracted/R173-kit`.
See `docs/R174-ENGINEERING-REPORT.md` and `docs/evidence/r174/build-paired.json`.

## Retained R173 features

**Source-level range-for loops** now compile directly to the existing HIR/SSA/
Machine representation on Linux x86-64. No new IR opcode or runtime dependency:

```kru
fn main()->i32 {
    var total := 0;
    for i in 0..10 {
        if i == 3 { continue; }
        total += i;
    }
    ret total;
}
```

The integral index is immutable in source and advances by one internally.
Both `start` and exclusive `end` are evaluated exactly once, in order,
before introducing the index into the loop scope. Valid index types are
`i32`, `u32`, `i64` and `u64`; the two bound types must agree. `break` and
`continue` work within nested loops. `..=` (inclusive) and custom steps are
not implemented. Existing 254-register/511-record constraints still apply.

Run `python3 tests/r173/test_for173.py` and
`python3 tests/r173/fuzz_for173.py`. See `docs/R173-ENGINEERING-REPORT.md`
for tests, footprint, benchmarks, and remaining architecture work.

---

# Kru R172 experimental working kit

R172 extends R171 with a compact, optional native memory/I/O runtime and two
small, true source-compiler additions. Production builds remain syscall-only:
no C/LLVM/Python/as/ld is run by `./kru` when compiling `.kru` source.

- `fn helper() { ... }` may omit `->i32`; a reachable fallthrough returns
  `i32(0)`. This is an intentional default, **not a unit/void type**.
- `isize` and `usize` are distinct spellings for the existing signed and
  unsigned 64-bit x86-64 scalar representations. Their ABI widths are 64 bits.
- `./kru runtime object core172 core.o` authenticates the optional 25-symbol
  native memory/slice/arena/file/narrow-integer object; ordinary source builds
  do **not** embed the object, and `.kru` source does not yet call those APIs.

Run the new tests with `python3 tests/r172/test_front172.py` and
`python3 tests/r172/test_core172.py`. See `docs/R172-ENGINEERING-REPORT.md`.

**Important:** 254 Machine-register IDs, arbitrary-sized struct call/return,
first-class `u8`/`bool`/`f64`, source pointers/arrays/I/O, line-aware debug ELF
information and a comprehensive scientific library remain outside this update.
Do not mistake native library coverage for completed language support.

---

# Kru R171 experimental working kit

R171 incrementally improves R170 with a conservative CFG inlining budget that
avoids one reproduced optimizer-induced Machine-register exhaustion, plus two
optional native arithmetic APIs (`mulwide171`, `isprime171`). See
`docs/R171-ENGINEERING-REPORT.md` for verification evidence and explicit
limits; **the 254 virtual-register format itself is not yet widened**.

# Kru R170 — Experimental Working Kit

This kit is a verified incremental update to R169.1, not a claim that every requested language, math or security capability has been completed. It widens source function calls to 16 integer ABI slots, supports deeper source nesting, and ships two **on-demand** assembly objects for exact u64 arithmetic and native memory/Linux I/O. Existing compiler and numerical libraries remain intact.

Quick commands:

```
./kru check examples/showcase/01_mixed_integers.kru
./kru runtime list
./kru runtime object modword170 modword.o
./kru runtime object core170 core.o
./kru verify
python3 tests/r170/test_front170.py
python3 tests/r170/test_modword170.py
python3 tests/r170/test_core170.py
```

See `docs/R170-ENGINEERING-REPORT.md` for tests, byte accounting, ABI contracts, and **remaining blockers**. `runtime/modword170/README.md` and `runtime/core170/README.md` describe native object use. `docs/R169.1-PATCH-REPORT.md` documents the inherited diagnostics and integrity fixes. A native object **cannot yet be called directly from Kru source programs**; memory, I/O and richer scalar types require compiler support.

Production `./kru` is a first-party syscall-only Linux x86-64 toolchain: it uses pinned native stages and requires no C, LLVM, Python, GCC or assembler during normal compilation. Python/binutils are used **only** by development tests and image originators. Release SHA-256 hashes provide integrity checks but are not signed provenance.

## R181 optional CPU dispatch

R181 adds `core181`, a SHA-pinned, freestanding assembly runtime object with
vendor-neutral CPU+OS feature detection and safe scalar → SSE2 → AVX2 → AVX-512
fallback. Run `./kru runtime object core181 output.o` to reconstruct it.
The production compiler and normal source builds do **not** automatically
vectorize or link this module. See `docs/R181-ENGINEERING-REPORT.md`.

## R189: Native source byte buffers and first-class f64 (experimental)

R189 extends the assembly-native wide source compiler with an opaque `buffer`
type, anonymous zero-initialized `buf(i32)` allocations, checked `b[index]`
loads and `b[index] = value;` writes, and `get`/`set` builtin equivalents.
Buffers pass between Kru functions. Each allocation is limited to 1 MiB,
and invalid indexes/bytes trap rather than accessing out of range. There is no
source-level free or general pointer/slice model yet.

The separate `f64` source type supports SSE2 arithmetic and ordered
comparisons. For exact bit semantics, use `f64bits(u64)` and `bits64(f64)`;
`float64(i32)` converts signed integers exactly. General decimal floating
literals such as `3.14` are not yet supported, and the internal Kru f64 ABI is
not the platform's external System V floating-point C ABI.

```kru
fn main()->i32 {
    let data: buffer = buf(16);
    data[0] = 40;
    data[15] = 82;
    ret data[0] + data[15];
}
```

Build with `./kru fast-build program.kru program.elf` or `./kru wide-build`.
Run `tests/r189/native_buffers_and_f64.sh` to reproduce the 176 new tests.
See `docs/R189-ENGINEERING-REPORT.md` for contracts, test scope and all
remaining architectural gaps. No QEMU cross-CPU claim has been made.

## R190 native buffer I/O and memory

The native wide source compiler adds `buflen`, `readbuf`, `writebuf`, `fillbuf` and `copybuf` over checked opaque `buffer` allocations. These functions are available automatically through the public `kru` CLI via the existing native wide fallback. Their native implementation uses x86-64 syscalls and baseline string instructions; no external runtime. See `docs/R190-ENGINEERING-REPORT.md` for exact bounds, side effects, tests and remaining architectural limitations. Use `tests/r190/native_buffer_io.sh` and `tests/r190/native_buffer_bulk.sh` for regression checks; `tests/r190/qemu_buffer_matrix.sh` needs an installed QEMU user-mode binary.

## R255 CPU-adaptive strict backend (incremental)

`ssa-wide-native` and `wide-native` generated Linux x86-64 programs now
probe only the CPU feature groups required by their bit-count operations:
POPCNT, BMI1/TZCNT and ABM/LZCNT. Runtime flags live in the existing RW
register arena, not writable executable pages. The baseline code is always
present and can be selected at compile time with `--baseline`; non-bitcount
programs remain byte-identical to R254 output in the audited cases.

This is a limited but real multiversioning implementation, not AVX2/AVX-512
vectorization or full compiler replacement. See `compiler/machine/WIDE255.md`,
`tests/r255/test_adaptive_cpu.py`, and `Kru-R255-Engineering-Report.md`.
The legacy retirement gate remains deliberately red.

## R256 ISA-adaptive bulk operations (strict native path)

`ssa-wide-native` and `wide-native` now support verified `fillbuf` and `copybuf`, including zero-copy view aliases, checked extents, and memmove overlap. When safe, generated Linux x86-64 code can use AVX2 or AVX-512F with runtime CPUID, OSXSAVE and XGETBV gating; the fallback is always portable. ERMS-capable hosts prefer REP for bulk transfers; `--baseline` suppresses all optional vector paths. Repeated bulk operations share code to reduce ELF size. See `compiler/machine/WIDE256.md`, `tests/r256/`, and `Kru-R256-Engineering-Report.md` for tests, measurements, and limitations.

### R264 strict-backend improvement

`ssa-wide-native` now avoids instruction-offset/fixup memory maps for IR32
operations that cannot require them. It also skips the relocation patch scan
when no relocations exist. See `Kru-R264-Engineering-Report.md` and the native
regression `tests/r264/test_sparse_relocations.py`. To rebuild the released
compiler from GNU assembly use `sh tools/development/rebuild_r264.sh`.

This is an incremental improvement only: nominal aggregates, general spilling,
full ABI/ownership/debug parity, large-source CFG migration, and native
self-hosting remain incomplete. `kru build` continues to preserve the mature
backend, and the R264 retirement gate must return failure until parity is
established.

### R265 strict-backend local aggregates

The native x86-64 assembly frontend can now lower flat, scalar-only nominal
`struct` locals directly to individually typed HIR/SSA registers, including
value copies, `let`/`var` bindings and field reads/writes. This subset supports
up to 64 nominal declarations with up to 16 scalar fields per type; aggregate
parameters/returns, nested aggregates, owner fields and FFI ABIs are **not**
supported by the strict path. `pub fn` is accepted in source scanning. Use
`sh tools/development/rebuild_r265.sh`,
`python3 tests/r265/test_flat_aggregates.py` and
`python3 tools/development/r265_retirement_gate.py`. The gate intentionally
blocks mature-backend retirement. See `Kru-R265-Engineering-Report.md`.

### R266 strict-backend internal flat aggregate parameters

The strict assembly-native frontend now permits flat nominal struct **parameters**
for internal Kru-to-Kru calls, scalarizing them into up to 16 typed Machine
arguments per function. By-value struct returns, FFI aggregate ABI, and
arbitrary aggregate-expression arguments are *not* supported. Reserved builtin
type names may not be redeclared as nominal structs. Test with
`python3 tests/r266/test_aggregate_parameters.py` and rebuild with
`sh tools/development/rebuild_r266.sh`. The R266 retirement gate remains red.
See `Kru-R266-Engineering-Report.md` for verification and limitations.

### R267 strict-backend single-field nominal returns

The assembly-native strict path adds a narrow **internal** scalar representation for a nominal struct with exactly one supported scalar field (`i32`, `u32`, `i64`, `u64`, `bool`, or `f64`). Example:

```kru
struct Result { value: i32 }
fn make()->Result { let p := Result{value:7}; ret p; }
fn main()->i32 { let r := make(); ret r.value; }
```

The result compiles and executes through `./kru ssa-wide-native`, including `--baseline`, without using the legacy compiler. The compiler enforces exact nominal types and does **not** permit `make()` to be used as a scalar `i32` just because its only field is `i32`. Multi-field returns still fail closed. Rebuild with `sh tools/development/rebuild_r267.sh`, test with `python3 tests/r267/test_scalar_nominal_returns.py`, and run `python3 tools/development/r267_retirement_gate.py` to see why the mature backend must be retained. The gate intentionally exits with failure.

### R268: nominal-return composition through the strict wide backend

For a one-field `struct P{x:i32}`, the strict native backend now accepts `use(make(n))` when `use` takes a by-value `P`, `make(n).x` when `make` returns `P`, and `ret P{x:expr};` inside a function returning `P`. The scanner enforces the *exact nominal type and field name*; it never silently erases a struct to an `i32`, and no calls route into `kru build`. These features use the already-supported single-field scalar ABI, not a new multi-field or external ABI.

Build/test with `sh tools/development/rebuild_r268.sh` and `python3 tests/r268/test_nominal_composition.py`. The retirement gate `python3 tools/development/r268_retirement_gate.py` deliberately fails because valid multi-field struct returns and broader v1 parity are missing. The previous R267 limitation about inline literals is superseded for this narrow subset.


### R269: typed inline nominal constructor arguments

The strict native frontend accepts a flat struct literal directly at a matching
by-value internal parameter, for example `sum(P{y:4,x:3})`. It evaluates every
field exactly once in source order, verifies complete and duplicate-free field
initialization, validates nominal identity and scalar types, then stages values
in declaration order for the existing 16-slot scalarized internal call ABI.
Nested calls preserve the outer argument state on the compiler stack.

This form is independently verified against expected behavior. The
unmodified R268 build rejected direct inline constructor arguments; after
R269 rebuild both `build` and the strict mode accept the tested form. That
does not prove full mature/strict parity. Use `python3 tests/r269/test_aggregate_literal_args.py` and
`sh tools/development/rebuild_r269.sh`. The gate
`tools/development/r269_retirement_gate.py` remains red because multi-field
aggregate returns, FFI and other v1 requirements are not implemented.


## R271 native two-field nominal return extension

- `./kru wide-native program.kru program.elf` now supports exactly two
  independent scalar fields in an internal nominal return value. Direct local
  returns, direct constructor returns, recursive forwarding, initializers,
  returned-value field reads, and passing returned values to scalarized
  nominal parameters are tested. Mixed i32/i64/f64 fields are supported where
  the R270 direct IR32 pair verifier accepts the scalar ABI.
- The native source frontend serializes a bounded KRMAC packet to versioned
  IR32; the independent wide-native verifier checks the result and pair
  captures before code generation. There is **no legacy fallback**.
- `ssa-wide-native` still **rejects these two-field returns**: its separate
  16-bit SSA/HIR lowering lacks multi-result transport. The existing mature
  `kru build` remains the production route for full language coverage.
- Three-or-more-field returns, external SysV aggregate interoperability,
  ownership-bearing aggregate results, and the full 32-bit source/CFG
  migration remain incomplete. Do not remove the legacy compiler.

Check with `python3 tests/r271/test_pair_source.py` and the intentionally
blocked `python3 tools/development/r271_retirement_gate.py`.

## R272 native safety and release transaction

R272 validates that the source-origin function directory forms an exact
non-overlapping record partition before the checked direct-IR32 adapter is
invoked. It also stages the SHA-pinned native backend and public CLI together,
including seed and resource metadata, with tested rollback for ordinary
publication failures. Run:

```sh
sh tools/development/rebuild_r272.sh
python3 tests/r272/test_pair_adapter_contract.py
python3 tests/r272/test_rebuild_transaction.py
python3 tools/development/r272_retirement_gate.py  # expected exit 1
```

`ssa-wide-native` still rejects two-field source returns, and `wide-native`
still rejects three-or-more-field returns. These are genuine incomplete
features. **R272 is not the completed v1 compiler; preserve `kru build`.**


## R277 opt-in SSA-guided Machine-emission proof

`./.kru-current/kru ssa-dce-native source.kru output.elf` removes a deliberately
small set of provably dead scalar definitions using both SSA demand tracing
and an independent whole-function source-register use audit. Use
`ssa-pair-native` for unchanged IR32 emission. The optimized output may differ
in bytes and size but must preserve runtime behavior and side effects. The
production compiler remains on its prior backend; **Kru v1 is not complete**.

Rebuild: `sh tools/development/rebuild_r277.sh`.
Test: `python3 tests/r277/test_ssa_dce.py`.
For exact capabilities and limitations see `compiler/machine/WIDE277.md` and
`Kru-R277-Engineering-Report.md`.

## Kru R282 native PHI Machine edge blocks

R282 adds `./.kru-current/kru-phi-machine <edge-index>`: consume the verified `KSED280!` SSA predecessor-edge manifest on standard input and emit a native `KMCF282!` packet containing spill-slot layout, ordered Machine copies, a critical-edge split descriptor and actual relocatable x86-64 copy-block bytes. See `compiler/machine/WIDE282.md`, `Kru-R282-Engineering-Report.md` and `tests/r282/test_native_phi_machine.py`. It is a **development bridge, not a complete direct SSA-to-Machine compiler or general register allocator**. The production `build` path and retirement gate are unchanged.

## R284 experimental Machine SSA arithmetic blocks

`sh tools/development/rebuild_r284.sh` publishes a seven-executable native generation, adding `./.kru-current/kru-ssa-machine`. The new command reads a bounded binary `KCFG284!` v2 machine instruction/PHI packet from standard input and writes an executable ELF on standard output. It supports typed integer and `f64` scalar SSA operations before predecessor-specific PHI transfers. See `compiler/machine/WIDE284.md` and `Kru-R284-Engineering-Report.md` for protocol, validation, test commands, and **explicitly outstanding full-function lowering/register-allocation requirements**. Default `kru build` is unchanged.

## R289 experimental source-CFG and compact ELF update

The production native compiler is retained unchanged. The new opt-in R289 tools can translate a restricted single source `if`/`else` or one-arm `if` with a provably constant pure-entry boolean into executable SSA Machine branch arms and PHI transfers. A separate compact emitter uses a 256-byte ELF code offset, reducing experimental ELF file size by exactly 3,840 bytes relative to R287's 4,096-byte layout while keeping executable machine bytes unchanged. See `Kru-R289-Engineering-Report.md` and `tools/experimental/r289/README.md`. These bounded tools do not complete Kru v1 or authorize retiring the existing backend.

## R293 first-party unified native build (development release)

The assembly-native `./kru unified-build SOURCE.kru OUTPUT.elf` now has a
second **verified** fallback: if the stable compiler and older wide backend
reject a valid two-field aggregate return, the same SHA-pinned wide compiler
is re-executed in strict IR32 mode. Source pair-return functions, recursion,
and loop-carried pair calls are covered by the R293 semantic tests. On that
route the CLI prints backend provenance to stderr; it does not silently
rename the experimental Machine backend as the production compiler.

`./kru build` is unchanged for compatibility, and
`./kru unified-check SOURCE.kru` checks without emitting an ELF. Both the
normal publish path and the native retry use Linux `renameat2` with
`RENAME_NOREPLACE`, so an output appearing during compilation cannot be
clobbered. A Linux kernel lacking this operation fails closed.

For the new end-to-end tests use
`sh tools/development/run_r293_checks.sh --quick`, or `--full` to repeat the
older compiler suites. The source-SSA-to-Machine replacement, complete ABI,
register allocation, native bootstrap, and legacy retirement are **not**
complete; see `Kru-R293-Engineering-Report.md`.
