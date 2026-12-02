# R246 — Executable 32-bit IR32 integer backend

**Status:** implemented and tested native codegen for a conservative, explicitly
restricted subset of `KRMIR242`. This is not the full-language 32-bit Machine
backend, not a full SSA optimizer, and not self-hosted Kru 1.0.

## Why a distinct lowering path

The R245 structural inspector proved `KRMIR242` can carry 32-bit record and
operand IDs, but `KRMAC178` still narrows those to 16-bit legacy tables. R246
adds `compiler/machine/wide246_native_ir32.S`, a separate freestanding assembly
emitter that consumes 32-bit fields **without narrowing**. Ordinary source and
legacy typed IR builds retain the R245 verifier, optimizer, ABI, CFG and SIMD
paths. Packets exceeding 65,535 total records automatically use this new path;
users can opt into it for smaller packets with wide IDs:

```sh
./kru wide-native program.krir32 program.elf
./kru wide-build program.krir32 program.elf   # automatically selects at >65,535 records
./kru-wide180 program.krir32 program.elf --wide-native
```

The `wide-native` operation accepts **one function only**, with **zero ABI
parameters**, whose result is i32 or i64. The executable exits with the low
8 bits of that return value using Linux `exit`. Accepted record opcodes:

| Opcode | Instruction | Type |
|---|---|---|
| 1 | 32-bit constant; sign-extend for i64 | i32/i64 |
| 2, 3, 4 | add, subtract, multiply (modulo 2^width) | i32/i64 |
| 6 | final return | i32/i64 |
| 7, 8 | unconditional and zero-conditional branches | 32-bit record targets |
| 11 | copy | i32/i64 |
| 19, 20, 21 | AND, XOR, OR | i32 |
| 25 | upper 32 bits of an i64 constant | i64 |
| 26, 27, 28 | AND, XOR, OR | i64 |

All other operations and multi-function modules are **rejected** in this new
path. R245's original broader compiled-language path still works, subject to
its own legacy limits. Neither path silently ignores unsupported operations.

## Memory architecture

- **Compiler preflight:** read-only IR32 packet verification, full 32-bit record
  and register indices, checked layout and integer arithmetic, type tag and
  immediate validation, no publishing before complete success.
- **Compile-time definite assignment:** an anonymous Linux `mmap` byte per
  declared virtual-register tag. Short, straight-line programs allow writes
  and reads in source order. At the first branch/jump, the set of provably
  initialized inputs is frozen. Every later read must use a value initialized
  before the first control transfer. This accepts useful loops with mutable
  preheaders but rejects general PHI control-flow graphs until full dominance
  and memory SSA are migrated. No uninitialized reads on a skipped path.
- **Native target storage:** generated executable makes one anonymous `mmap`
  of `8 * value_count` bytes, writable-on-demand, and addresses typed virtual
  registers at `[r12 + 8 * id]`. No giant preallocated stack frame, garbage
  collector, VM, libc, or dynamic linker. The kernel reclaims the pages on exit.
- **Relocations:** an independent demand-committed pair of u32 arrays stores
  the native code offset for every record and each branch's rel32 position.
  Branch targets are proven in-bounds before any code is emitted and patched
  only after full emission. Generated code uses baseline x86-64 instructions.
- **ELF:** native static PIE-style ET_DYN (one RX PT_LOAD, GNU_STACK NX),
  updated file/memory sizes, exclusive output creation only after validation,
  no executable on malformed/unsupported input.
- **Budget behavior:** the compiler's input/output resource-profile ceilings
  are still enforced. Large builds use `rebuild_r246.sh --input-mib ...
  --output-mib ...`; the default release profile is 4 MiB input/8 MiB output.

## Validation evidence

`tests/r246/test_wide_native.py` includes 500 deterministic randomized
integer-expression comparisons (i32/i64, high IDs), 96 randomized loop
executions, high-index forward/backward branches, four >65,535-record
executable programs, a 100,000-dependent-record chain, 18 malformed/rejected
packets and public/direct-compiler parity tests. Older R242–R245 tests were
rerun; the former R245 assertion that all 100K-record packets must fail was
updated because that valid integer packet now executes. Non-integer/unsupported
wide instructions still fail closed.

**Scale witness (expanded profile):** input 21,000,095 bytes; 1,000,001 IR
records; 1,000,005 register-tag slots; 24,000,317-byte generated ELF; 0.144 s
observed compile wall time including process start and OS memory sampling;
48,768 KiB compiler peak RSS. Generated executable ran and returned the
expected result; runtime sample peak RSS was 31,232 KiB. These are single-run
resource observations, not statistical latency claims. The generated program
has a million-step dependent addition chain, not dead independent constants.

## Crucial missing work

This is **not** a unified full-language, dynamically sized HIR/SSA compiler.
It lacks arbitrary multi-function calling/recursion, SysV aggregate ABI,
full register allocation for wide machine IDs, unrestricted CFG/dominance,
PHI lowering, arbitrary source frontend scaling, exceptions/traps beyond
unsupported rejection, floating point, vectorization on this path, DWARF,
FMV/CPUID dispatch, ARM64/GPU, full standard libraries, and self-hosting.
Those remain on the 1.0 implementation roadmap. Do not read 1M successful
integer records as evidence those systems were completed.
