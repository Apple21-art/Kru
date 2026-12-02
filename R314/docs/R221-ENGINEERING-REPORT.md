# Kru R221 — Live-CFG Verification and Safe Native ELF Publication

**Baseline:** R220 | **Build:** freestanding Linux x86-64-v1 native assembly | **Status:** complete R221 release, **not complete Kru 1.0**.

## Engineering changes

### A. Postoptimization definite-assignment proof (production and debug)

R220 already verified original Machine IR definite assignment before optimization and rechecked typed record shapes afterward. It did not redo the control-flow must-definition proof on what code emission *actually retains*. R221 now repeats the native CFG worklist verifier **after** constant propagation, CFG simplification, CSE and dead-value pruning.

The second analysis treats each `o182_dead` record as a fallthrough no-op rather than allowing a removed instruction to define a register. Reachable branches and retained instructions retain their normal successor/def-use behavior. All reachable retained uses must be defined on **every** predecessor. A missing surviving definition rejects the entire compile before an ELF is created. The original preoptimization verifier remains intact.

An important verifier-state dependency was found and resolved in development: the second walk must get a distinct 16-bit dense-value-map epoch (`1025 + function index` versus the preoptimization epoch `257 + function index`) instead of resetting `slot_count` while retaining stale slot stamps. This prevents an undersized must-definition bitset and erroneous results. Both verifier walks reuse the R211 demand-mapped, per-value-width bitset arena; the new pass does not introduce another persistent large matrix.

An explicit `R221_VERIFY_NEGATIVE_TEST` **assembly-only test configuration**, never used in production, simulates deletion of a known live definition from a valid raw Machine packet. The release test proves the altered compiler refuses to publish an output. This is a real negative test of the new proof, not just a test that the verifier accepts known-good programs.

### B. Output file publication and permission preservation

The native compiler now opens an output ELF with **0600** permissions rather than granting execute permissions before all bytes have been written. It still uses `O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW` and refuses to replace an existing path. It retries interrupted writes, rejects zero-byte / error writes, checks `fchmod` and `close`, and invokes its existing cleanup/unlink path when these fail.

Only after the entire ELF has been written does the compiler grant executable permissions. The final mode is `0755 & ~original_umask`, preserving the caller's umask behavior; it reads and restores `umask` in its single-threaded process. On Linux `close(EINTR)` is **not retried**, because the descriptor has already been closed and a retry can target an unrelated reused descriptor. This is **not full atomic pathname publication**: the 0600 nonexecutable destination is visible while being written. Full atomic rename/link staging would require a different writer design.

### C. Native integration and correctness coverage

- `tests/r221/native_integration.sh` passes **140 checks**: 20 identical generated-ELF comparisons against untouched R220 across four optimization/debug/ISA modes; matching program exit status/output; raw typed rejection; no overwrite of existing files; umask 022 and 077; baseline instruction scan; and the independent deliberate misoptimization test.
- `tests/r221/integer_model_oracle.py` is a **development-only** oracle, not a production dependency. It runs 160 generated branch/mutation/shift/multiplication programs in four native build modes: **640 matching executions** against independently computed signed 32-bit behavior. All source compilation and execution is performed by the native compiler and native programs.
- The complete R220–R180 regression chain and fixed-point native bootstrap passed after all modifications. This includes ownership, SysV/XMM ABI, DWARF, register allocation, optimizer, baseline-ISA, and 5 GiB sparse-memory tests.
- Normal compiled ELFs remain byte-identical to R220 in the measured 20 fixture/mode pairs; no per-program runtime checks or additional CPU instruction requirements were added.

### Footprint and timing

The stripped wide compiler ELF remains **74,448 bytes**. Native `.text` is **64,361 bytes** versus **64,144 bytes** in R220 (+217 bytes); `.bss` remains **19,929,936 bytes**. The additional verification performs extra work; this is a correctness-oriented upgrade, not a universal speedup claim.

On a 5,300-assignment source with five trials each, measured wall-clock times ranged **0.02–0.13 s for R220** and **0.02–0.13 s for R221** (scheduler/cache effects dominate two-decimal timing). Peak RSS was **43,136 KiB** in every measured trial. These figures do not prove a performance improvement or cost on all workloads.

## Explicit completion boundary

This release does **not** implement a unified full-language HIR/SSA pipeline, general aggregate/C FFI, unrestricted GPR/XMM register allocation, complete static ownership/escape proofs, broad libm semantics, non-x86 backends, or cross-generation QEMU execution. The old narrow frontend and the native wide fallback remain separate paths in the CLI. R221's native postoptimization proof operates on the existing mutable typed Machine IR; it is not SSA construction.

See `docs/R221-COMPLETION-GATES.md` for the remaining independently testable architecture gates. **R221 is finished as a release; Kru 1.0 is not.**
