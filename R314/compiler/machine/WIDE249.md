# R249 — Verified SSA/CFG handoff into IR32 native lowering

## Real native command

```sh
./kru ssa-wide-native SOURCE.kru OUTPUT.elf
# Equivalent direct assembly-native command:
./kru-wide180 SOURCE.kru OUTPUT.elf --ssa-wide
```

The command is intentionally **source-only**. It rejects `KRMIR242`,
`KRMAC178`, and `KRHIR228` input packets rather than treating external IR
as source with source-level ownership proofs. Input and output are handled
through Kru's existing checked, exclusive publication mechanism. Failed
compilation creates no executable.

## Execution stages

1. Compile normal Kru source with the native source parser in HIR mode.
2. Build and verify typed SSA, dominance, PHI edges, effects, and memory
   provenance under the existing bounded `R228` SSA graph.
3. Perform verified CFG/SSA-to-Machine lowering with edge-specific PHI
   copies and ABI argument staging, then re-enter the ordinary typed
   Machine shape/definite-assignment verifier.
4. Export the reverified Machine packet as `KRMIR242`/`KRMTYP42` in memory;
   no intermediate file is published.
5. Reuse the real R246–R248 native IR32 verifier and emitter, with full
   32-bit record and virtual-register fields on **that side** of the bridge.

R249 sets `r225_effect_mode` explicitly when entering the SSA compilation
path. Without this, valid HIR control-flow input can fail effect checking.
It also waits for `r228_ready` before passing the SSA-lowered Machine packet
to the IR32 exporter; an unlowered HIR must never reach native emission.

## Compatibility

`wide-native`, `build`, `emit-ssa-machine`, `emit-ir32`, and all old
versioned-IR modes remain unchanged. The SSA route is opt-in because it
adds compilation work and some otherwise legal old-wide programs may still
fail the new emitter's conservative CFG verifier.

For supported programs, R249 tests require byte-exact ELF parity between
`ssa-wide-native` and the explicit `emit-ssa-machine` -> `emit-ir32` ->
`wide-native` route. The tested language patterns include arithmetic,
recursion, f64 calls, and a 501-function call chain. Both source routes
are fully native assembly, no C/LLVM/Python compiler dependency.

## Explicitly not finished

This is an integration of an existing **bounded** full-language SSA frontend
with an existing **subset** native wide backend, **not** a single unlimited
HIR/SSA arena or full-language wide executable. SSA-stage virtual register
and record IDs still use the legacy representation and budgets; wide IR32
cannot lift those ceilings retroactively. Some valid variable-merge,
loop-carried and buffer/ownership programs still require `kru build`.
Full general register allocation, unrestricted f64 and external SysV ABI,
aggregate/FFI, complete floating-point semantics, SLP SIMD, FMV, ARM64,
GPU and self-hosting remain open. The new command does not claim otherwise.

## Evidence

```sh
python3 tests/r249/test_ssa_wide_native.py
python3 benchmarks/r249/compare_compilers.py --samples 40
```

Regression evidence and measurements: `Kru-R249-Engineering-Report.md`.
