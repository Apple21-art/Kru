# Kru R218 — Native compiler multi-track engineering report

**Release:** R218, 13 November 2026  
**Source baseline:** R217 native assembly compiler, unchanged reference retained for differential testing.  
**Status:** production compiler rebuilt and inherited regression chain passed. **Not a complete Kru 1.0 compiler.**

## Engineering priority

R218 is a deliberately multi-system upgrade, rather than another one-builtin release. It modifies source parsing, typed raw Machine IR, the optimizer and side-effect model, definite-assignment operand reservation, native x86-64 register and stack lifetime tracking, the native code emitter, driver help/versioning, and regression testing. All production compilation continues to use the project's assembly-only compiler and pinned native driver. Python is used only for optional generation of reproducible *test fixtures* and release bookkeeping.

## 1. Reuse SSE2 for source `sqrt64`

`fn main()->i32 { let f:f64=sqrt64(float64(9)); if f==float64(3) {ret 87;} ret 1; }`

The existing raw Machine opcode 61 already emitted `sqrtsd`. R218 exposes it as `sqrt64(f64)->f64`, preserving its former u64 bitcarrier raw Machine convention. The source compiler, typed validator and emitter agree on the source-level f64 signature; no C or libm runtime is linked.

Verification includes exact squares, positive infinity, positive and negative zero, negative-domain NaN, and MXCSR runtime rounding on `sqrt(2)` (down/up results differ by exactly one ULP). This is **one** correctly integrated elementary operation, not a complete libm implementation.

## 2. Conservative XMM0 producer reuse

For a live adjacent SSE2 producer, an immediately following f64 add/sub/multiply/divide, sqrt or compare can reuse XMM0 instead of converting the value from its integer carrier back to XMM0. The safe condition requires the same virtual destination/source, a surviving producer, the same function, **no intervening IR operation**, and no incoming branch edge into the consumer. The branch-target predicate uses the final R209 8192-byte bitmap, **not** the `o182_target` bytes reused as dead-record flags. The XMM optimization itself is conservatively disabled for debug compilation.

In the existing-source floating-point chain fixture, generated ELF size was **696 bytes in R217 and 691 bytes in R218**, with the same result. This is a fixture-specific five-byte reduction, **not** a universal throughput improvement or unrestricted XMM register allocation.

## 3. First-party Linux syscall calling convention

`linux_syscall(number:i64, arg0:i64, ..., arg5:i64)->i64` is a typed, explicitly low-level kernel interface. Its new typed Machine opcode **103** stages a syscall number and up to six `i64` arguments, then emits native Linux x86-64 `syscall` with:

| Meaning | Register |
|---|---|
| syscall number / return | RAX |
| arg0, arg1, arg2 | RDI, RSI, RDX |
| arg3, arg4, arg5 | R10, R8, R9 |

Raw Linux negative `-errno` values are returned unchanged; no libc wrapper, dynamic linker, C FFI or errno global is involved. The compiler reserves all staged arguments in definite-assignment analysis, lifetime coloring, register scoring, and its emitter. Optimizer passes treat opcode 103 as effectful even when its result is unused. Malformed raw Machine packets are rejected before output publication: invalid arity, nonzero reserved immediate, incorrect typed stages, wrong destination/tag and undefined inputs.

**Safety and portability limitation:** this is an unsafe kernel interface. A `buffer` is an opaque revocable handle, not a syscall pointer, and cannot be passed as `i64` implicitly. The caller is responsible for syscall numbers, pointer validity, kernel ABI, resource ownership and error handling. It is **not** arbitrary extern C FFI and is Linux x86-64-specific.

Verification exercises real `getpid`, `dup`, `close`, `mmap` and `munmap` syscalls, including six arguments, loops, forward functions, unused effectful calls, bad-packet rejection and integration with `own`/`defer`.

## 4. Repair a verified pre-existing CFG code-generation defect

The older R187 RAX peephole was documented as safe only for a straight-line predecessor. In reality it examined `o182_target`, a scratch table whose storage R182 later aliases with `o182_dead`. At emission time, the table **no longer identified branch targets**. A target immediately after an unexecuted producer could skip the required reload from the real virtual value and compute the wrong result.

R218 instead checks the final, surviving-branch bitmap (`r209_target_bits`) and builds that bitmap even for `--debug`. This is a **correctness fix**, not a speed tweak. A version-independent raw Machine fixture containing `GETC`, a dynamic branch and typed SSE2 arithmetic produced:

| Binary | Expected result | Actual result |
|---|---:|---:|
| R217 baseline | 95 | **3 (wrong)** |
| R218 | 95 | **95 (correct)** |

Both compilers accept the same valid R217-compatible packet; R218 returns 95 in optimized, debug, baseline and combined modes. An additional raw fixture repeats the hazard while exercising opcode 103. The regression fixture is included in `tests/r218/valid_r217_cfg_peephole.raw`.

## 5. Type and verifier consistency

The original pre-optimization definite-assignment CFG proof remains mandatory. The verifier's reservation path now recognizes all seven staged i64 values for op103 and uses the canonical R214 third-operand classifier rather than an independently maintained list. In debug compilation, a separate, fail-closed **post-optimization typed Machine IR audit** rechecks every transformed record's type after CSE and dead-record marking, before ELF publication. This is **not** a second SSA or post-optimization definite-assignment analysis. It deliberately does not rerun the original input CFG proof on noncompacted, sideband-pruned records because the two representations have different liveness semantics.

## Tests and measurements

- **423 focused R218 checks** passed in optimized, debug, baseline and combined modes, including exact native instruction checks and malformed input rejection.
- The **entire R217–R180 inherited native regression chain passed**, including R217 owned parameters, R216 moves and CFG owned returns, R215 ownership transfer, R214 liveness/cleanup, ABI/DWARF, R212 allocator stress, R211 verifier, the 5 GiB sparse-memory regression, baseline ISA scan and native fixed-point bootstrap.
- A separate reference run compared **40 original R217 source/mode combinations**: **40/40 matching behavior and 40/40 byte-identical output ELFs**. These fixtures do not exercise the new operations or the repaired CFG defect.
- R217 stripped wide compiler **70,352 B**; R218 wide compiler **74,448 B** (**+4,096 B ELF allocation/page alignment**). The executable text load grows from `0xee77` to `0xf3cc` bytes (**+1,365 B**). Static BSS mapping size is unchanged. R217/R218 CLI executables are 42,136/42,312 bytes (**+176 B**), largely help/version text. These costs are explicit.
- R217/R218 floating-point chain fixture: **696 B / 691 B** generated ELF. A reduction in one program is not evidence of general speedup.
- QEMU cross-generation execution was **not performed**; QEMU was not present. The inherited baseline x86-64 mnemonic scan passed, but does not replace cross-generation execution tests.

### Reproduction (development environment)

```sh
sh tools/development/rebuild_r218_native.sh
sh tests/r218/native_multitrack.sh
./kru build tests/r218/chain_fp.kru /tmp/chain.elf
./kru wide-build tests/r218/linux_syscall6.kru /tmp/sys.elf --baseline
```

The ordinary `kru build` and `wide-build` routes accept R218 native syntax. The older `kru check` command still uses a narrower frontend and is **not** a supported validator for `linux_syscall`; use the native compilation path or the new regression tests. The `kru` binary verifies its pinned compiler SHA-256.

## Work that is still NOT finished

A complete Kru 1.0 needs a unified *full-language* HIR/SSA lowering pipeline, unrestricted global GPR+XMM allocation, a general escape/borrow checker, aggregate SysV and extern C ABI interoperability, broad IEEE/libm functionality, Linux portability abstraction, ARM/AArch64 and other backends, full cross-generation QEMU validation, and language-wide conformance/fuzzing. An unsafe syscall primitive and a local XMM peephole **cannot be substituted** for general FFI or global allocation. R218 is a tested multi-track compiler upgrade, not a claim of universal language completeness.
