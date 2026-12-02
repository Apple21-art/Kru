# Kru R281 — Correct 64-bit CALL result publication

**2026-11-18 · Native assembly compiler correction · Legacy retirement remains blocked**

## Engineering result

This release corrects a real, independently reproduced code-generation defect in the verified direct IR32 native compiler and its SSA-verified source routes. In R280, the primary result of a CALL was written with the value of the global `r246_type` emission variable left by an earlier operation, not the call's independently verified destination type. When that preceding operation was 32-bit, the emitter wrote `EAX` to a stack slot even for an `f64`, `i64` or `u64` primary return. It lost the high 32 bits. The paired secondary `RDX` capture was already a 64-bit store, which made struct field order change behavior.

The corrected code at `compiler/machine/wide246_native_ir32.S`, label `.L248_call_frame_ready`, loads `r246_tags[dst]` into `r246_type` before invoking `r246_store_rax`. These tags are independently checked by the existing IR32 call verifier against the callee's return tag. The code changes actual machine instruction width (`mov [slot],eax` versus `mov [slot],rax`) and does **not** alter source parsing, SSA proofs, the IR32 wire format, or generated-runtime ABI definitions. The normal production build mode remains as before.

## Reproduction and observed behavior

Minimal semantic counterexample:

```kru
struct P{x:f64,y:i32}
fn f(n:i32)->P{ret P{x:float64(8),y:7};}
fn main()->i32{let p:=f(2);ret p.y+(p.x==float64(8));}
```

The old pinned R280 binary produced status **7** from this exact program. The rebuilt R281 binary produces the expected **8**. Both generated ELF files were **561 bytes**, but their SHA-256 hashes differ because the call-result store was corrected. This issue also explains the R280 report's conditional reassignment example; the branch was **not** the root cause. The emitted f64 primary value was truncated at the caller.

## Independent regression evidence

| Verification | Result |
|---|---:|
| R281 independent call-width semantic checks | 2,781 passed |
| R280 native SSA PHI edge export and scheduler oracle (updated semantic expectation) | 17,470 passed |
| R279 native parallel-copy scheduler | 187,135 passed |
| R276 cyclic CFG/SSA differential | 1,296 passed |
| R277 SSA DCE differential | 3,108 passed |
| R278 forward-only DCE differential | 747 passed |
| R281 versioned generation rollback and contention | 37 passed |
| Historical R242–R271 tests | 35/35 scripts passed |
| Cooperative rebuild lock across all historical entrypoints | 90/90 rejected a competing writer |

The new R281 suite exercises primary `f64` results in two-field returns, false/true branches, loops, forwarded calls, field-order permutations, high-bit `u64`/`i64` results, both fields `f64`, and single-result 64-bit calls. Each accepted program runs and is checked against an independently calculated expected exit status, not just bytewise equality with the previous backend. R280's old test expected status 7 to track the known defect; R281 updates that test to require correct status 8.

R281's generation publisher reuses the R280 all-or-nothing generation switch, independent pinned backend hash, cross-generation cooperative lock and native PHI edge helper. Build-time stop-ship smoke tests require correct `f64` and `u64` primary returns.

## Exact scope and remaining work

This is a **machine-emission correctness fix**. It does not insert the extracted PHI transfers into machine blocks, split critical edges, allocate physical GPR/XMM registers, implement spilling, or retire the inherited IR32 emitter. The native PHI scheduler is still a separate verified executable. The existing `KSED280!` and `KPMV279!` wire formats are intentionally unchanged. No performance advantage is claimed; the 561-byte reproduction has the same file size in both versions.

Unfinished v1 work includes full SSA-to-Machine lowering, critical-edge rewriting, register allocation and spill slots, aggregate/FFI ABI coverage, ownership/lifetime behavior, full floating-point semantics, DWARF, CPU-adaptive optimization coverage, and bootstrap/QEMU parity. The repaired test is *not* proof that every floating-point case is correct. Legacy retirement remains blocked.

## Rebuild and verify

```sh
sh tools/development/rebuild_r281.sh
./.kru-current/kru --version
python3 tests/r281/test_64bit_call_returns.py
python3 tests/r280/test_ssa_edge_pipeline.py
python3 tests/r281/test_generation_publisher.py
./kru verify
```

Python scripts are offline testing and packaging only; Kru production compiler and PHI executables are native x86-64 assembly using kernel syscalls, with no C, LLVM, VM or GC runtime dependency. SHA-256 manifests provide local consistency, not signed provenance or guaranteed power-loss durability.
