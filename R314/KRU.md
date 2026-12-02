## R290 — native runtime-input CFG lowering (experimental)

Adds one source-derived `getc()` byte read, signed i32 comparison including inverted predicates, and truly
runtime-dependent branch to the opt-in compact SSA Machine pipeline. Version 3
of `KCFG284!` adds validated runtime slots while retaining byte-identical
version 2 emission. A two-executable native generation is committed through one
atomic `CURRENT` pointer under the shared writer lock. The established compiler
is unchanged and legacy retirement remains blocked. Details and regression
instructions: `tools/experimental/r290/README.md`.

Kru R283: native branch/PHI Machine CFG ELF linking proof (opt-in).
The established compiler is unchanged. This is not full SSA-to-Machine codegen.
See compiler/machine/WIDE283.md and Kru-R283-Engineering-Report.md.

# Kru R276 — Experimental native cyclic CFG/PHI SSA32

R276 adds a conservative opt-in loop-PHI analysis for two-result source
programs. It retains the mature native IR32 emitter and the old SSA path,
while recognizing loop-carried SSA identities in a bounded native assembly
proof. Run `sh tools/development/rebuild_r276.sh` and
`./.kru-current/kru ssa-pair-native source.kru output.elf`.
See `compiler/machine/WIDE276.md` and the R276 engineering report.
**This is a development increment, not a v1 completion.**

# Kru R275 — Experimental native acyclic CFG/PHI SSA32

The opt-in `ssa-pair-native` command now checks two-field return values through
straight-line functions and **acyclic** branch/merge graphs. PHI values are
separate typed identities, each with independently checked predecessor-edge
operands and backward liveness. This is an SSA proof on the verified IR32
packet: the original native IR32 emitter still generates the executable.

Rebuild a complete compiler/CLI generation using
`sh tools/development/rebuild_r275.sh` and invoke
`./.kru-current/kru ssa-pair-native source.kru output.elf`.
This path rejects loops, unsupported ownership/FFI and unsafe CFG constructs;
ordinary `wide-native` retains its old behavior. This release is **not Kru v1**.

---

# R274 release note

New opt-in `ssa-pair-native` proves two scalar return values as distinct native
32-bit SSA definitions for straight-line source, using typed use-def and
backward liveness. General PHIs, 32-bit parser IDs, full register allocation,
ownership, complete aggregate ABI, self-hosting and legacy retirement are **not**
implemented. Use `sh tools/development/rebuild_r274.sh` to publish immutable
native compiler/CLI executable pairs and atomically switch `.kru-current`.
Read `Kru-R274-Engineering-Report.md` before using root migration.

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

# R262 note

The IR32 compatibility import now preflights its exact converted size before
writing `outbuf`. This prevents writing outside an 8 MiB output arena with a
larger configured input arena. It does not lift the source record ceiling or
change the strict native IR32 emitter's API.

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

## R257 strict wide-native migration update

CPU-adaptive x86-64 bulk operations now independently detect ERMS even when
AVX or XGETBV OS state is unavailable. Repeated checked byte buffer get/set
snippets are shared in straight-line programs; backedges or calls conservatively
keep accessors inline to avoid hot-path call overhead. All optional SIMD still
has a portable fallback. Release is incremental, not full language parity:
`kru build` stays on the mature backend; see `Kru-R257-Engineering-Report.md`.

Kru R253 incremental wide backend: see `Kru-R253-Engineering-Report.md` for tests and remaining gaps.

# Kru R250 — CFG join widening

R250 upgrades the opt-in `ssa-wide-native` path with definite-assignment verification over the actual predecessor graph, plus signed i32/i64 comparisons. It can compile simple source-level `if/else` merges and accumulator loops that R249 rejected. It does **not** supersede `kru build`. The new compatibility gate prevents retiring the legacy backend before full buffer/ownership/libm/I/O coverage and deeper parity suites.

# Kru R249

R249 integrates the *existing verified HIR/SSA/CFG lowerer* with the scalable IR32 native backend for a supported typed subset, through `./kru ssa-wide-native source.kru output.elf`. See `compiler/machine/WIDE249.md` and `Kru-R249-Engineering-Report.md`. The mature `build` and previous `wide-native` routes remain untouched. This is not complete wide SSA, arbitrary-PHI codegen, unrestricted register allocation or full-language coverage.

# Kru R248

Recursion-safe IR32 native calls with hybrid stack/mmap activation frames; source-level early returns and integer equality; SSE2 f64 operations and ordered comparisons in the wide scalar subset. This is a **verified incremental release**, not full-language SSA/FFI/self-hosting. See `Kru-R248-Engineering-Report.md`.

---

## R247 native wide typed calls

The opt-in `kru wide-native` command now accepts both typed IR32 and supported ordinary Kru source. It lowers acyclic multi-function i32/i64 calls and 0–16 typed arguments directly to native ELF using the wide 32-bit IR representation, with function-local value banks and tail-jump recognition. See `compiler/machine/WIDE247.md` and `Kru-R247-Engineering-Report.md`; this is not yet general wide SSA/ABI/recursion.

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

# Kru R243: Wider native Machine codegen

Read `compiler/machine/WIDE243.md` for the R243 verified lowering range,
implementation and remaining 16-bit internal constraints. R243 is not yet
full wide-ID SSA or a finished 1.0 compiler.

---

# R242 status: wide-ID wire, mapped source staging

Read `compiler/machine/WIDE242.md` for the 32-bit transport layout, the
checked import contract and the limits **still retained by native lowering**.

# Kru R241: Native SSA demand-commit and developer budget

See `docs/R241-Engineering-Report.md` and `tests/r241_ssa_arena.py`. Stable graph handles, writable 64 KiB blocks, and a configurable SSA budget are included; wide IR and full-language general SSA remain unfinished.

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

# Kru R237 — native byte-SIMD backend extension

The working native backend now recognizes three-stage bitwise byte maps and
independent two-buffer byte bitwise operations, with guarded SSE2 code and
source-order scalar fallback. See `README.md`, `compiler/machine/WIDE237.md`,
and `docs/R237-ENGINEERING-REPORT.md`. This is not a complete general SSA
auto-vectorizer or full Kru 1.0 release.

---

# Kru R235 native compiler update

R235 adds an assembly-native small-constant-bound SIMD exclusion and a
spill-frame-aware unroll budget. The pinned public CLI and direct backend are
rebuilt, and source/typed-Machine equivalence is tested. See
`docs/R235-ENGINEERING-REPORT.md` and `compiler/machine/WIDE235.md`.
Kru's full-language self-hosted compiler is not yet complete.

---

# Kru R234 native compiler update

R234 adds code-size-aware scalar loop unrolling, an opt-in aggressive mode, and
independent SIMD/unroll disable flags. See `README.md` and
`docs/R234-ENGINEERING-REPORT.md` for command examples and regression evidence.

---

# R227 native SSA-to-Machine lowering — current build

R227 adds `kru ssa-lower-build SOURCE|TYPED_IR OUTPUT.elf`: an opt-in native
SSA-def/use-driven Machine register rewrite for verified straight-line scalar
functions, with a second native correspondence proof. Branches, PHIs, loops,
calls, ownership, and unsupported effects still use the R226 verified backend.
The complete source HIR / general SSA backend is **not finished**. See
`docs/R227-ENGINEERING-REPORT.md` and `compiler/machine/WIDE227.md`.

# R226 — Typed SSA dominance and value-identity codegen (newest)

R226 keeps the R225 assembly-native compiler and adds **real per-use dominance checks, exact opcode/type provenance, and nonconstant SSA value-identity simplification**. Opt-in `ssa-effect-opt-build` uses the graph to optimize eligible integer operations, and `kru ssa-check` verifies an entire SSA graph without publishing an output. New tests and the pristine R225 comparison compiler are in `tests/r226`. See `compiler/machine/WIDE226.md` and `docs/R226-ENGINEERING-REPORT.md`. **Full language HIR/SSA and generalized SSA lowering remain incomplete.**

## R225 production SSA effect ordering (opt-in)

`kru emit-ssa-effects` exports `KRSSA225` version 2, with a conservative
sequencing-token flow through branches, loops, calls, ownership operations,
traps, and kernel/buffer I/O. `kru ssa-effect-opt-build` requires native
value/PHI/effect verification before using R224's safe scalar SSA codegen.
`emit-ssa` preserves the R223 format. See `compiler/machine/WIDE225.md`.

# R224: SSA-guided native machine-code optimization

The native wide compiler's new `--ssa-opt` / `kru ssa-opt-build` path verifies
R223 SSA PHI input sets in native assembly, proves selected scalar constants
through CFG joins, and lowers those facts back into the actual Machine stream
used for native ELF generation. The previous `ssa-build`, typed IR export and
default commands remain unchanged. See `compiler/machine/WIDE224.md` and
`docs/R224-ENGINEERING-REPORT.md`. This is a verified, bounded subset—not
the completed full-language HIR/SSA pipeline or Kru 1.0.

# R223 native SSA graph interface

`kru emit-ssa SOURCE.kru|FILE.krmach FILE.krssa` exports verified typed
SSA value/phi nodes, CFG predecessor edges, ABI parameter identities and
complete Machine IR operand-use links. `kru ssa-build SOURCE FILE.elf` runs
the value SSA graph verification as an additional compiler gate before the
unchanged native ELF backend. This is **not yet** full HIR, memory SSA,
SSA optimizer code generation or a complete compiler. See
`compiler/machine/WIDE223.md` and `docs/R223-ENGINEERING-REPORT.md`.

# R222 native compiler notes

The pinned native frontend now exports its typed `KRMAC178`/`KRMTYP78`
Machine IR through `kru emit-ir`, supports `kru wide-check`, and probes large
stack frames at 4-KiB strides in the generated x86-64 machine code. Source,
optimized MIR proof, ABI and ownership checks remain in the native compiler.
`--emit-ir` exports *pre-optimizer typed Machine IR*, not full-language SSA.
See `compiler/machine/WIDE222.md`; Kru 1.0 remains incomplete.

# R221 compiler verification addendum

The native R221 compiler executes a second CFG definite-assignment worklist proof after Machine IR optimizations and DVE, ignoring eliminated definitions. This supplements (rather than replaces) the existing input proof and output type audit. Output ELF files remain nonexecutable until fully written and their final modes honor umask. See `docs/R221-ENGINEERING-REPORT.md` and `docs/R221-COMPLETION-GATES.md`. Unified full-language SSA, aggregate FFI and additional backends remain open.

---

# R220 native compiler addendum

R220 introduces an 8x denser allocator occupancy representation, a release-mode
post-optimizer typed-IR audit, and Linux EINTR retry behavior for generated
console operations. The tested R219 functionality remains available. This is
Linux x86-64 only and does not complete unified HIR/SSA, general FFI,
complete borrow analysis, unrestricted XMM allocation, or AArch64 codegen.

Details: `docs/R220-ENGINEERING-REPORT.md`.

# R219 native compiler addendum

Checked `readfd64`/`writefd64` accept live revocable buffer handles and
arbitrary Linux file descriptors, returning i64 counts or raw `-errno`.
Their typed IR opcodes 104/105 are effectful and fully tracked through
optimizer, must-def, stack and GPR passes. Native `kru build`/`check` and
`unified-build`/`unified-check` now recognize verified wide-native fallbacks
(including `linux_syscall`). See `compiler/machine/WIDE219.md` and
`docs/R219-ENGINEERING-REPORT.md`. R219 is tested, **not Kru 1.0**.

---

# R218 native multi-track compiler addendum

Source-level SSE2 `sqrt64(f64)`, local XMM0 reuse, a typed zero-to-six-argument
Linux kernel syscall operation and strict Machine validation are integrated
across the native compiler. The R187 RAX straight-line peephole now checks
surviving CFG branch targets instead of a dead-flag overlay, fixing an actual
wrong-result bug reproduced against R217. See `compiler/machine/WIDE218.md`
and `docs/R218-ENGINEERING-REPORT.md` for contracts and limitations.

---

# R217 native owned-parameter addendum

`fn consume(own x:buffer)->i32` requires `consume(moveown(local))` at every
call, handing LIFO cleanup to the callee. Functions can forward or return
their owned parameters from the root block. See
`compiler/machine/WIDE217.md` and `docs/R217-ENGINEERING-REPORT.md`.

---

# R216 native ownership scope addendum

Newly supported: `own b:buffer=moveown(a);` for same-scope `own` bindings,
standalone `{ ... }` resource-lifetime blocks, and control-flow-verified
`->own buffer` returns from all branches. Moved-from binding use and unsafe
cross-scope moves fail compilation. See `compiler/machine/WIDE216.md` and
`docs/R216-ENGINEERING-REPORT.md` for exact semantics and caveats.

---

> **R215:** Source-owned return (`->own buffer` and `ret moveown(name)`) plus caller-side `own name:buffer=owned_call(...)`. See `docs/R215-ENGINEERING-REPORT.md`. Other language components remain experimental.

# Kru R212 — Assembly-native priority allocator upgrade

This working kit extends R211 with a bounded max-heap register-priority pass,
function-local live-interval occupancy, and adaptive saturation controls.
Production code generation stays freestanding assembly-native. See
`docs/R212-ENGINEERING-REPORT.md` and `compiler/machine/WIDE212.md`.

**Status: tested development release, not Kru 1.0.** Major compiler-wide SSA,
ownership, extern ABI, IEEE and multi-target work is incomplete.

---

# R201 whole-function facts and typed float conversions

The current experimental release integrates native global unique-definition
integer facts across verified CFG edges and native typed i64/f64 conversions.
See `docs/R201-ENGINEERING-REPORT.md` for actual results, build commands,
and limits. This is not full-language SSA, ownership, or ABI completion.

---

# R199 native wide compiler update

The x86-64 backend now uses up to five physical GPRs in verified scalar-only
leaf functions (RBX/R14/R15 + R10/R11), stably orders closed lifetimes for
stack coloring, and emits compact stack-frame instructions. See
`docs/R199-ENGINEERING-REPORT.md` and `compiler/machine/WIDE199.md`.
The full wide HIR/SSA, aggregate ABI, ownership and portability roadmap is
still incomplete.

# Kru R195 Experimental Working Kit

**New since R194:** the assembly-native wide backend now allocates up to
three frequently used R194-colored locations to real callee-saved x86-64
registers (RBX, R14, R15), weights loop uses, compacts spill slots, and
preserves the normal call ABI with selective save/restore. No source syntax
or runtime memory representation changed. This is not complete SSA/GPR
allocation, multi-architecture support or a finished general compiler.
See [docs/R195-ENGINEERING-REPORT.md](docs/R195-ENGINEERING-REPORT.md)
and [compiler/machine/WIDE195.md](compiler/machine/WIDE195.md).

## Historical notes

# Kru R194 Experimental Working Kit

**New since R193:** the assembly-native Machine backend now computes
control-flow-aware value lifetime intervals and reuses 8-byte stack-frame
slots for nonoverlapping virtual values, including intervals protected
across nested backward edges. The allocator has bounded analysis costs and
falls back to unique slots when necessary. This **does not** constitute a
full GPR register allocator or unified wide HIR/SSA compiler. The R193
64-bit buffer API, R192 pooled views and R191 overlap-safe copying remain.
See [docs/R194-ENGINEERING-REPORT.md](docs/R194-ENGINEERING-REPORT.md) and
[compiler/machine/WIDE194.md](compiler/machine/WIDE194.md).

## Historical notes

# Kru R193 Experimental Working Kit

**New since R192:** native i64-sized buffers with `buf64`, `buflen64`,
`get64`, `set64`, `subbuf64`, `fillbuf64`, `copybuf64`, `readbuf64`, and
`writebuf64`; checked signed-i32 legacy access on large buffers; the previous
1 MiB `buf` limit is lifted. One optional sparse 5 GiB regression passed,
but host `mmap` rejected larger allocations, so no 1 TiB execution is claimed.
See [docs/R193-ENGINEERING-REPORT.md](docs/R193-ENGINEERING-REPORT.md) and
[compiler/machine/WIDE193.md](compiler/machine/WIDE193.md) for exact API,
compiler integration, reproduction and unresolved architecture gaps.

## Historical notes

# Kru R192 Experimental Working Kit

**New since R191:** view descriptors use checked 4 KiB native slabs (256 views per slab) instead of one `mmap` per view, and the native wide source compiler reports approximate line/column locations for rejected source. R191's zero-copy views and overlap-safe `copybuf` remain intact. The full unified compiler, ownership system and universal optimizer are not finished. See [docs/R192-ENGINEERING-REPORT.md](docs/R192-ENGINEERING-REPORT.md) for source, measurements, tests and caveats.

## Historical notes

# Kru R191 Experimental Working Kit

Native zero-copy buffer views and overlap-safe `copybuf` are now available through ordinary source builds; see [docs/R191-ENGINEERING-REPORT.md](docs/R191-ENGINEERING-REPORT.md). The production compiler is freestanding assembly/machine code. The full generalized wide-SSA architecture, complete aggregates and ownership, automatic CPU multiversioning and other major systems remain unfinished.

## Historical notes

# Kru R185 Experimental Working Kit

The native wide source compiler now accepts multi-function scalar programs with typed arguments, forward calls and recursion, and the ordinary commands retain the verified capacity-triggered fallback. See [docs/R185-ENGINEERING-REPORT.md](docs/R185-ENGINEERING-REPORT.md). Full wide typed SSA, general aggregates, source memory and universal vectorization remain unfinished. The native production compilation paths do not invoke Python or a host compiler; historical development tests may have independent dependencies.

## Historical notes

# Kru R169.1 Patched Working Kit

Native source/compiler fixes are described in
[docs/R169.1-PATCH-REPORT.md](docs/R169.1-PATCH-REPORT.md).
`./kru verify` audits the Working Kit with the optional Python 3 helper.
**Many language and ABI gaps remain open.**

## Historical usage and release notes

# Kru R167

Use the Daily archive for Linux x86-64. Preserve executable permissions when
extracting it. The Working Kit includes assembly sources and development tools.

```sh
./kru --version
./kru fast-build program.kru program
./program
./kru check program.kru
./kru runtime list
./kru runtime object science164 qr.o
./kru bootstrap
```

The compiler, import resolver, linker, numeric commands and bootstrap use native
executables. Daily includes the pinned repair data and 15 native runtime object
libraries. `bootstrap` explicitly verifies and reconstructs stages. Normal
compilation verifies the selected stages and repairs missing images as needed.
Existing developer test and benchmarking commands in the Working Kit have their
own dependencies, including historical Bash test runners.

Source complex values carry IEEE binary64 bits in the two-register struct ABI.
R166 speeds up compensated multiplication and division when the component
exponents fit the fast path. Magnitudes use hardware square root and can differ
in their last bits from the former approximation. The source
`f64_sqrt_bits(u64) -> u64` intrinsic follows the caller's MXCSR controls.
Native QR uses
caller-owned row-major double buffers through [its ABI](include/kru_science164.h).
It exposes factorization, full-column-rank least squares, Q and Q-transpose
application, thin Q, and row-major panels of right-hand sides. The
[science160 ABI](include/kru_science160.h) exposes fixed-kernel real FFT plans
and checked convolution. See [exact number theory](docs/math164-number-theory.md)
and [the mathematics atlas](docs/R164-MATH-ATLAS.md) for the existing math API.

The indexed math pack loads a selected scalar function and its dependencies.
IDs are release-specific. `runtime/pack164/FUNCTIONS.tsv` lists 67 scalar APIs.

```sh
runtime/pack164/loader.elf runtime/pack164/math164.kpack 74 18446744073709551615
runtime/pack164/loader.elf --emit runtime/pack164/math164.kpack 1 > all67
chmod +x all67
./all67
```

Direct calls write eight little-endian result bytes and accept up to six unsigned
decimal integer-register arguments. Emitted roots accept zero arguments or Linux
argc. The [pack contract](docs/pack164-loader.md) describes the format and trust
boundary. The pack and loader retain their R164 protocol and path names.
Normal source builds still resolve source modules. Complex pairs and native-buffer
QR use their own APIs.

Verify the archive or installed driver against a trusted external digest. The
pack loader validates selected blocks against its embedded root. See
[the engineering report](docs/R167-ENGINEERING-REPORT.md) for measured latency,
memory, size, and qualification.

## R264 — sparse relocation bookkeeping (2026-11-17)

The strict SSA-wide IR32 emitter now uses demand-driven relocation scratch.
It does **not** allocate a per-record start-offset map unless the validated IR32
contains `BR` or `BRZ`, and it does **not** allocate a per-record fixup map
unless the IR contains a branch, `CALL`, or `PUTS`. A program without any
relocations also skips the final linear fixup scan. All target/fixup validation
still runs, and emitted ELFs are byte-identical on the tested workloads.

Build with `sh tools/development/rebuild_r264.sh` and test with
`python3 tests/r264/test_sparse_relocations.py`. Run
`python3 tools/development/r264_retirement_gate.py` to verify the deliberately
blocked legacy-retirement decision. See `Kru-R264-Engineering-Report.md`.
This does **not** remove the 32,767 source record ceiling, implement nominal
aggregates, replace general register spilling, or establish v1 parity.

## R265 — flat nominal scalarization (2026-11-17)

The strict source/HIR/SSA backend now handles complete local flat-struct
constructors, independent value copies and checked scalar field access and
assignment, with nominal metadata held only in compiler scratch. The
implementation is GNU x86-64 assembly, not a source rewrite or legacy backend
fallback. Aggregate parameters/returns and full ABI/ownership parity remain
unimplemented; the retirement gate still intentionally fails. See
`Kru-R265-Engineering-Report.md` and `tests/r265/test_flat_aggregates.py`.

## R266 — internal nominal parameter scalarization (2026-11-17)

Strict native calls can pass existing flat nominal locals by value using
field-typed scalar Machine arguments (16 total flattened slots). Struct returns,
external aggregate ABI and full-language retirement parity remain incomplete.
See `Kru-R266-Engineering-Report.md` and `tests/r266/test_aggregate_parameters.py`.

## R267 — internal single-scalar-field nominal returns (2026-11-17)

The strict SSA-wide source path can now return nominal flat structs of **exactly one supported scalar field** via the verified scalar return ABI. Both `ret local;` and a matching `ret other_function(args);` are supported. A local may be initialized from a nominal-returning call. Full nominal type identity is retained in compiler metadata, and nominal calls are rejected in scalar expression positions.

**Not supported:** multi-field or nested struct return, owned fields, inline `ret Struct{...}`, external SysV aggregate ABI, aggregate DWARF, and overall v1 parity. The retirement gate deliberately blocks legacy removal. See `Kru-R267-Engineering-Report.md`, `tests/r267/test_scalar_nominal_returns.py`, and `tools/development/r267_retirement_gate.py`.

## R268 — strict nominal return composition (2026-11-17)

The assembly-native SSA-wide frontend now supports three additional forms for **one-field nominal struct returns**: direct by-value forwarding to a compatible nominal parameter (`consume(make())`), immediate field projection (`make().field`), and a directly returned one-field literal (`ret P{x: expr};`). Exact nominal identity is validated at every boundary; a returned nominal cannot be treated as an ordinary scalar without a named field. Source parsing and Machine IR generation remain native assembly; no C, LLVM, VM, or Python runtime is introduced. Existing portable CPU and guarded SIMD code-generation paths remain unchanged.

**Important:** R268 supersedes R267's explicit rejection of inline `ret Struct{...}` for this *single-field* subset only. Multi-field returns, nested aggregate return types, external SysV aggregate ABI/FFI, general register spills, wide source/CFG records, complete ownership and DWARF parity, general auto-vectorization, and native bootstrap remain unresolved. `kru build` still uses the mature path, and `r268_retirement_gate.py` deliberately exits 1.

Rebuild: `sh tools/development/rebuild_r268.sh`. Regression: `python3 tests/r268/test_nominal_composition.py`. See `Kru-R268-Engineering-Report.md` for measured scope and evidence.


## R269 — typed inline aggregate arguments (2026-11-17)

New native assembly parser module: `wide269_aggregate_literals.S`. Calls may
pass `P{field:value,...}` directly where a source formal expects the identical
flat nominal type. Values are evaluated once in source order and staged in
declaration order; invalid or repeated fields, missing fields, wrong nominal
identity, incompatible scalar types, and overflowing argument slots reject
before executable publication. The existing Machine IR and CPU adaptation
remain unchanged. This is internal Kru-to-Kru scalar replacement, **not** a
SysV aggregate ABI or aggregate return implementation. Multi-field returns
remain a parity blocker. The unmodified R268 frontend rejected this direct literal; on the rebuilt
R269 distribution, normal `build` accepts it too. New tests use independent
oracles, without mislabeling this as exhaustive mature/wide parity.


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

### R272 status

The source-origin pair-return IR32 adapter now checks nonempty contiguous
function record partitions before native verification. The native release
builder stages the SHA-pinned backend and public CLI together and tests
rollback on three injected failures. `ssa-wide-native` multi-value returns,
3+ aggregate returns and complete v1 parity remain unfinished. See
`compiler/machine/WIDE272.md`.

R282 compiler note: native PHI edge-block code generation is available as an opt-in standalone component (`kru-phi-machine`, `KMCF282!`). It does not alter compiled-program emission, claim complete register allocation, or retire the legacy backend. See `compiler/machine/WIDE282.md`.

R289 adds an opt-in native source-CFG bridge for one typed, forward `if/else` or one-arm `if`, with statically proven pure entry predicates, explicit predecessor-specific SSA/PHI values and a byte-compatible compact native Machine emitter. It does not change the selected production generation. See `Kru-R289-Engineering-Report.md`.
