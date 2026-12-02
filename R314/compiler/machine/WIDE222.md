# R222 — Verified typed Machine IR boundary and native stack probing

This is **Kru's existing wide Machine IR protocol**, not a claim that the source language now has a unified HIR/SSA or a general FFI ABI. The R222 additions are implemented in the freestanding x86-64 assembly compiler and driver.

## Machine IR as a first-class build artifact

`kru-wide180 source.kru output.krmach --emit-ir` publishes a typed `KRMAC178`/`KRMTYP78` binary and optional `KRMSTR87` literal trailer. Export occurs **after input structure, type, and definite-assignment checks** but **before optimizer passes**. `kru-wide180 output.krmach program.elf` accepts the exported bytes through exactly the same verified compilation path as source input. This permits a separate frontend and backend invocation without a host assembler or linker.

Public driver: `./kru emit-ir source.kru output.krmach` verifies the pinned wide compiler and exports the protocol. `./kru wide-build output.krmach program.elf` uses the same backend. Existing `source-machine`, `typed-machine`, and older SSA commands use different earlier IR stages; R222 does *not* pretend they are a unified source grammar or SSA implementation.

`kru-wide180 source.kru ignored --check` and `./kru wide-check source.kru` validate without opening the output path. Check-only includes the pre-optimizer typed IR/definite-assignment checks, all existing optimizations, and the post-optimizer type/CFG must-definition checks; it **does not perform ELF emission**, so it is not a full code-generation exhaustiveness proof. The same applies to binary IR inputs.

`--emit-ir` and `--check` cannot be combined. They are intentionally incompatible with `--debug` because the interchange does not encode full source-level debug scopes or line metadata. `--baseline` is allowed with either. Bad input or unsupported flag combinations fail before output creation. IR output is data mode `0644 & ~umask`; compiled ELF uses `0755 & ~umask`. Both remain exclusively created, no-symlink, and fail-closed. The compiler does not overwrite existing files.

The IR retains current hard limits: 256 functions; up to 16,383 instructions per function; 65,535 records total; 16,384 tracked values; a 4 MiB input buffer; x86-64-only lowering. The record format has not changed. Existing Machine IR can have nonzero unused legacy fields; R222 does not claim global canonicalization of that historical protocol.

## Guard large generated stack frames

`r195_frame_slots` produces the actual function frame size after GPR allocation and stack-slot coloring. R222 inserts 4-KiB page-stride probes when the computed frame reservation is 4 KiB or larger. Each full-page reservation emits exactly:

```text
48 81 ec 00 10 00 00     sub rsp, 4096
48 83 0c 24 00           or  qword ptr [rsp], 0
```

The remainder reuses the existing 8-bit or 32-bit frame-size encoding. Page sizes are 4096 bytes on the supported Linux x86-64 target. The read-modify-write probe is idempotent and never clobbers integer/XMM argument registers; it changes only flags, before any function body. 4096-byte increments preserve 16-byte SysV alignment. Existing small frames have **exactly the original prologue**. This is stack-clash hardening, *not* an unlimited stack, alternate CPU backend, or guard-page setup feature.

## Test and build

```sh
sh tests/r222/native_ir_pipeline.sh
sh tests/r222/native_stack_probes.sh
sh tools/development/rebuild_r222_native.sh
```

The R222 targeted suites cover round-trip identity of optimized ELF outputs, owner transfers, mixed integer/XMM calls, checked kernel/FD I/O, floating-point, raw IR witness preservation, check-only safety, public driver routes, file modes, conflicting modes, malformed input and large-stack machine instruction checks. The full inherited regression chain is retained, including bootstrapping. Two historical differential tests are intentionally updated to permit *only confirmed stack-probe byte differences*; runtime behavior comparisons remain mandatory.

**Open:** full-language AST/HIR/SSA, unrestricted GPR/XMM allocation, complete ownership inference, generic aggregate/C ABI + relocatable external linker, libm/IEEE conformance, and non-x86 backends.
