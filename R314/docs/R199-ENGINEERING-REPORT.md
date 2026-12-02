# Kru R199 — integrated GPR, lifetime and emitter architecture update

12 November 2026 · Experimental Linux x86-64 native compiler working kit

## Implemented concurrently

1. **Native GPR allocation:** `compiler/machine/wide199_leaf.S` adds
   conservative eligibility for a two-register caller-saved leaf bank,
   R10/R11, on top of the three callee-saved R195/R196 registers. A function
   containing even one surviving call, syscall, buffer, floating-point or
   unknown-effect record cannot use the additional bank. All original
   allocation and interference checks remain mandatory.
2. **Frame lifetime allocation:** `r199_order_slots` stably sorts R194's
   loop-closed intervals by final beginning record using a bounded counting
   sort. This corrects virtual-ID-order bias in the stack-coloring heuristic.
   It does not pretend to compute full CFG liveness or SSA phi functions.
3. **Baseline x86-64 emitter:** compact `sub rsp,imm8` prologues, compact
   signed-disp8 frame loads/stores, and redundant full-width move-store
   avoidance. The emitter keeps its original wider encodings as fallback.
4. **Verification:** a dedicated R199 differential suite, deterministic
   generated programs, negative eligibility checks, inherited native
   suites, rebuild/CLI/bootstrap and optional sparse large-memory execution.

## Independently compared fixture

The same 110-repetition, six-input scalar arithmetic leaf was compiled by
untouched R198 and by R199. Both returned **6**, with no emitted stdout.
Generated ELF sizes:

| Compiler | Generated executable |
|---|---:|
| R198 | 8,509 bytes |
| R199 | 6,641 bytes |

The improvement is **1,868 bytes (21.95%) on this specific fixture**; this
must not be extrapolated to all programs or mistaken for an execution-speed
measurement. Disassembly confirms both `mov r10,rax` and `mov r11,rax` are
present in the generated leaf. An effectful function containing `buf64`,
`subbuf64`, `set64`, `get64`, and `putc` correctly avoids those assignments.

## Correctness and limits

The syscall-free eligible opcode list is deliberately restrictive. R10/R11
are ABI caller-saved and not saved in function prologues. Calls and emitted
syscalls never coexist with their promotion; caller functions that invoke
leaf functions cannot promote to them. The R12/R13 descriptor-slab state,
all callee-saved register conventions, and frame-stack alignment remain
unchanged. No ISA beyond baseline x86-64 is required.

This release remains bounded by the R198 16-bit value IDs, per-function record
limits, maximum output buffer, three persistent promoted callee-saved GPRs
plus up to two leaf-only caller-saved GPRs, and conservative loop interval
approximations. There is no general graph-coloring allocator, complete SSA
pipeline, ownership checker, broad aggregate ABI, DWARF, multiversioning,
or ARM backend. QEMU is absent in this build environment; cross-generation
execution remains unverified.

The packaged library catalog and historical compiler stages are inherited.
Their presence does not establish new whole-library validation. The archive's
unsigned SHA256SUMS is an accidental-corruption check, not a signed publisher
identity or source authentication system.
