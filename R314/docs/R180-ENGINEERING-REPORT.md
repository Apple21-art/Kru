# Kru R180 — Native wide source path and x86-64 baseline checks

12 November 2026 · Linux x86-64 · **Experimental, bounded language subset**

## Concrete implementation

R179 accepted `KRMAC178` machine packets containing 16-bit virtual-register IDs, but ordinary `.kru` source still stopped at 254 byte-sized IDs. R180 adds `compiler/machine/wide180_source.S`, a handwritten x86-64 assembly source frontend **included in the native wide backend**. It parses a restricted `.kru` source directly, constructs 12-byte `KRMAC178` records and per-register type witnesses, then immediately invokes the same native wide verification/ELF emitter. It never emits a narrow HIR/SSA packet, never translates IDs into an 8-bit bank, and does not spawn Python, C, an assembler, linker, or LLVM.

Entry point: `./kru wide-build input.kru output.elf` (also accepts `input.wmach`). The `kru` driver SHA-256-verifies `kru-wide180` before executing it. The dedicated backend is 17,184 bytes, compared with R179's 13,024-byte Machine-only backend. The native public CLI is 35,824 bytes. Normal `kru build` and `fast-build` still use the previous optimizing frontend/SSA pipeline. They are not silently switched to the bounded wide frontend.

## Source constructs supported by the R180 frontend

A single, zero-parameter `fn main() -> i32|u32|i64|u64` with braces; immutable `let` and mutable `var` scalar locals; `:=`, `=`, explicit types, `+=`, `-=`; decimal 32-bit-range literals, signed unary minus; `+`, `-`, `*`, `==`, signed `<`/`>`, unsigned 64-bit `<`/`>`; parentheses; `if`/`else`, `while`, `break`, `continue`, `ret`; nested lexical blocks and `//` comments. Shorter return syntax defaults to `i32`; an omitted final return returns zero. More complex constructs are **rejected**, not silently miscompiled. Depth is bounded to 64 blocks and 64 recursive parentheses/unary operators. The native wide backend imposes 511 records **per function**, 4 MiB input, and 8 MiB output. That still limits program size independently of virtual ID width.

**Not supported on the new source path:** multiple functions and source calls, imports, structs and general aggregate ABIs, arrays, pointers, first-class floating-point variables, source I/O, source `for`, full integer literal range, memory SSA, and the existing narrow SSA optimization passes. Those still work only to the extent the previous `build` path supported them. This is therefore a genuine end-to-end *source subset* with native 16-bit IDs—not completion of the whole `.kru` compiler migration.

## Executed tests on this Linux host

- A 301-identity scalar source program compiled and exited 45 (the source result is 301, observed modulo 256 via Linux exit status). This fails in the old source frontend with its 254-register diagnostic.
- A 255-simultaneously-live source program with 255 initialized values plus a chain of additions compiled to 510 wide records and exited 255. It uses 509 distinct 16-bit value IDs.
- Typed `i64` arithmetic, nested `while`, `if`/`else`, mutable compound assignment, `break`/`continue`, signed negative literals, and immutable-assignment rejection passed.
- Nine inherited R179 wide-Machine fixtures passed: 255-live registers, 16 arguments, loop, join, highest tested ID, SSE2 bit-carrier math, signed division overflow, unsigned division, and division-by-zero.
- Inherited `kru build` and `fast-build` produced identical ELF bytes for a scalar source fixture (exit 35).
- Native bootstrap passed with updated native CLI pin and seed chunks. A disassembly mnemonic screen for above-baseline ISA instructions passed for the public CLI and wide backend.
- `tests/r180/native_source_wide.sh` records 17 explicit checks. `tests/r180/differential_scalar.sh` additionally passed **120 deterministic source programs**, comparing the original optimizing compiler, the wide source compiler and an independent shell arithmetic oracle (loop, break/continue, and conditions). In all, 137 focused source checks passed. This is *not* full test-suite coverage or a proof of every possible program.

## CPU compatibility and verification limitations

The default target is Linux **x86-64 baseline (x86-64-v1)**: integer x86-64, SSE2 (mandatory on x86-64), 64-bit mode, and Linux syscall ABI. No AVX, AVX2, AVX-512, BMI, FMA, or vendor-specific instructions are intentionally emitted in the scalar wide backend. Generated code remains static ET_DYN (PIE), RX code with an NX stack. Native CLI and compiler images are static ELF executables with no libc dependency. They are not automatically compatible with pre-x86-64 Intel/AMD, 32-bit x86, ARM, Windows, or non-Linux kernels.

`tests/r180/check_baseline_isa.sh` scans disassembly for selected post-baseline mnemonics; it is a **heuristic**, not proof of full ISA compliance. `tests/r180/qemu_cpu_matrix.sh` runs real compiler + generated ELF under QEMU user-mode with `qemu64`, `Conroe`, `Opteron_G1`, `Opteron_G3`, `Westmere`, and `EPYC`. The matrix was **not executed** in this sandbox because `qemu-x86_64` is not installed, and outbound networking/DNS prevented installation. This limits the release's compatibility claim to the baseline design, local native execution, and static scan. Additional QEMU system/full-OS testing is needed for older-kernel compatibility, syscall behavior, CPUID variants, and genuinely distinct hardware.

For an environment with QEMU installed, run:

```sh
./tests/r180/qemu_cpu_matrix.sh
```

An unsupported CPU model causes a failure rather than being counted as a pass. Existing optional numerical kernels, other native objects and old runtime stages have **not** all been audited under every CPU model; their feature dispatch must be independently checked before claiming whole-kit compatibility.

## Next structural work, not yet completed

1. Version and widen the complete source-HIR/SSA value fields, per-function type tables, PHI/edge copies, optimizer def-use and Machine lowering, while preserving old stream replay. This is required before ordinary `kru build` can support wide IDs for every construct.
2. Extend the wide frontend to multi-function source, generic source calls, real aggregates and memory; merge it with the optimizing native pipeline rather than retaining two separate fronts.
3. Replace the stack-first wide emitter with a small register allocator using spill/reload certificates; use the R177 physical verifier and independent native execution to catch incorrect moves.
4. Execute QEMU user and system model suites, including early AMD and Intel x86-64 baselines, then separate ISA dispatch tests from OS/syscall tests.

## Security and supply chain

Invalid source is rejected before output publication; the inherited backend rejects unassigned paths and type-witness mismatches. Output paths are exclusive and cannot be symlink-overwritten. SHA-256 pins check internal consistency and tampering, **not publisher identity**. No cryptographic signing is claimed. The existing R178 Python research bridge remains in historical development files but is never executed by the R180 wide-source compiler or CLI.
