# Kru R284 — Native typed SSA Machine definitions and executable CFG

**Incremental development release · 2026-11-18 · Linux x86-64 · native assembly**

## Scope

R284 continues the R283 predecessor-edge Machine CFG and verified PHI-copy path. It adds an opt-in, syscall-only **typed SSA scalar arithmetic instruction emitter** with actual x86-64 GPR and SSE2 XMM instructions inside executable predecessor basic blocks. The results flow through the unmodified R282 parallel-copy schedule to a common successor. This is the first bounded R28x path that calculates SSA results itself instead of only copying preinitialized values.

The original full-function IR32 code generator, `wide-native`, `ssa-pair-native`, `ssa-dce-native`, `ssa-edge-native`, and default `build` remain unmodified in semantics. The mature production backend is not retired.

## Implemented

- New native assembly source `compiler/machine/tools/ssa_machine284.S` and executable `.kru-current/kru-ssa-machine`.
- Packet `KCFG284!` v2: up to 256 typed scalar instructions on each of two predecessor edges; verified R282 typed layout and PHI machine packets; 32-bit SSA identities.
- GPR integer copy, add/sub/mul/xor/and/or; XMM scalar `f64` add/sub/mul/div; exact 64-bit operand transfer through spill slots.
- Two-pass value-definition validation, dominance-like per-branch use-before-def checks, rejection of cross-edge reads, duplicate SSA definitions, PHI result redefinitions, condition clobber and bank mismatches.
- Executable basic blocks containing source registers, destination stores, predecessor branches, R282 PHI transfer code, patched successor jumps and raw-u64 observable result.
- Register policy: fixed RAX/RCX and XMM0/XMM1 working registers, stable stack-spilled SSA values, and block-local consecutive-result reuse. This **is not a general interference allocator** and does not support calls or ABI-preserving register allocation.
- R284 immutable seven-executable release generation and shared kernel writer lock. The rebuild checks real source-derived SSA PHIs plus independently emitted arithmetic before publication, both branch choices.

## Correctness and limits

The source-derived input supplies **verified PHI edges only**; the new 16-byte SSA operation records are built explicitly, because the full source SSA instruction stream has not yet been exported and lowered. The R284 new Machine code path is therefore an honest intermediate execution oracle, not an independent full Kru function compiler. Its last two scratch slots and critical-edge relocations inherit R282/R283 contracts.

The bounded tool rejects invalid metadata without publishing partial ELF. Its static ELF uses executable read-only code and a non-executable stack. Native code requires only baseline x86-64 SSE2, with no dependency on LLVM, C, Python, JIT or a runtime dynamic loader. Perl/Python appear in offline testing/release tools only.

## Verification

Current verification results are recorded separately in `Kru-R284-Verification.json`. Important suites include the new randomized integer/f64 and 256-definition branch stress, invalid SSA cross-branch and use-before-def cases, 1,000 mutated packets, inherited Machine-PHI execution, prior call-width correctness and historical compiler regression suites. An interrupted first historical sweep was explicitly rerun in smaller groups and **all 35 historical scripts eventually passed**. No unfinished check is counted as passed.

## Measured native-tool latency

The standalone R284 linker was measured on the test host by launching the native executable and collecting its ELF output. These are not whole-Kru compiler or generated-program speed results. With 100 repetitions, one SSA arithmetic instruction per predecessor produced a 4,384-byte ELF, with a **0.3461 ms median** end-to-end launch/verification/serialization time. With 50 repetitions, 256 dependent SSA operations per predecessor produced a 26,277-byte ELF, with a **0.3161 ms median**. The ordering of these timings is dominated by measurement noise and process startup; no general speedup is claimed. The exact run counts, minima and maxima are in `Kru-R284-Benchmark-Results.json`.

## Final release audit

The R284 production backend is byte-identical to the R283 backend (`a1c15fc2d3be...`). Both copies of the new PHI+arithmetic release smoke execute correctly; the new typed Machine suite passes 2,256 assertions, the release publisher 91, and all 93 rebuild scripts refuse concurrent writers. All 35 historical compiler regression scripts passed across two batches; ten retained R276–R283 regression files passed. The seal includes a clean-extraction rebuild and an independent manifest check. The hash manifest is locally consistent but unsigned, not a provenance guarantee.

## Remaining v1 blockers

- Export *real* SSA instruction streams (including effects/calls) from the source compiler, and build general Machine CFG blocks from them.
- Implement lifetime/interference-aware physical GPR/XMM allocation, spilling and live-range splitting over full CFGs; preserve SysV call/return ABI and callee/caller-saved registers.
- Insert PHI transfers and critical-edge rewrites into full emitted Kru functions with loops, recursion and exceptional exits.
- Complete aggregate/FFI ABIs, ownership and reclamation, floating-point details, DWARF, vectorization/unrolling, adaptive CPU ISA, source-level optimizer validation and native bootstrap/QEMU cross-generation parity.
- Keep the legacy retirement gate closed until complete correctness, debug, compatibility, performance and deterministic rebuild parity is established.

**R284 is an executable, opt-in Machine-SSA arithmetic bridge; Kru v1 is not complete.**
