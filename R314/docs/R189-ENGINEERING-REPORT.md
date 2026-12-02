# Kru R189 — Native bounded buffers and source f64

12 November 2026 · Linux x86-64 · Experimental working kit

## Implemented

R189 extends the **assembly-native wide source compiler** and its typed
KRMAC178 Machine verifier/emitter. It does not introduce C, Python, LLVM,
libc, a VM, a third-party assembler or a linker in the *production* compile
path. Binutils and a POSIX shell were used offline to originate and test the
native release images. The public `build`/`fast-build` commands retain the
previous optimized narrow path where it succeeds and use the pinned native
wide compiler for unsupported new syntax.

### Source byte buffers

- Type tag **9** represents an opaque `buffer` handle, distinct from integers.
- `buf(i32_length) -> buffer`: maps zero-initialized anonymous private memory
  using the Linux `mmap` syscall, with a checked 8-byte length header.
- `get(buffer, i32_index) -> i32` and `set(buffer, i32_index, i32_byte)`;
  equivalent indexed source syntax: `b[i]` and `b[i] = value;`.
- Buffers can be passed to and returned from regular Kru functions (internal
  scalar ABI) and aliased; separate allocations are independent.
- A buffer's length is limited to **0..1,048,576 bytes**; zero-byte buffers
  are valid but cannot be indexed. Invalid lengths, negative or oversized
  indexes, negative/oversized stored bytes, and syscall allocation errors
  trap with exit status 101. No hidden integer-to-pointer coercion is provided.
- The narrow source frontend cannot compile these expressions itself; the
  native wide fallback does so on ordinary build commands.
- Allocations are reclaimed by the OS at process exit; there is **no source
  `free`, generic pointer arithmetic, slices, realloc, memory SSA, threaded
  allocator, or cross-process lifetime guarantee**. This is a bounded byte
  buffer primitive, not a complete memory manager.

### First-class floating-point source subset

- Type tag **10** distinguishes `f64` from its `u64` bit carrier.
- `float64(i32)` uses baseline SSE2 `CVTSI2SD` and is exact for all i32s.
- `f64bits(u64)` and `bits64(f64)` reinterpret IEEE-754 binary64 bits exactly.
- Native source operators `+ - * / == != < <= > >=` lower through typed
  wide Machine opcodes 44..47 and 55..59, using SSE2. Comparisons are ordered
  and reject NaN as true except `!=`, as IEEE-754 requires. `+0 == -0` is true.
- Calls/returns use Kru's internal **GPR bit-carrier ABI** for `f64`, not the
  external System V C floating-point ABI; external interop requires a bridge.
- Decimal literals such as `3.14`, floating-point casts beyond the listed
  three constructors, arbitrary rounding-mode control, transcendental source
  APIs and vectorization are **not yet implemented**. The compiler rejects
  unknown literal syntax rather than silently rounding it incorrectly.

### Native IR / optimizer correctness

- New opcodes 52..59 are shape-checked and type-checked before emission.
- `buf` handles cannot be forged with typed constants, including from a
  malformed raw Machine packet. The entrypoint cannot reinterpret `argc` as
  an opaque buffer pointer.
- Must-definite-assignment verification covers the additional `set` input
  register. Memory allocation, reads and writes are treated as observable,
  potentially trapping operations and are never eliminated by dead-value
  pruning. The native wide compiler's other optimizations remain enabled.
- New code uses syscalls and the original x86-64-v1 baseline (SSE2), so no
  AVX, BMI, or vendor-specific instructions are required for this feature.

## Verification evidence

- `tests/r189/native_buffers_and_f64.sh`: **176 tests passed**, including 160
  deterministic dynamic array programs checked against POSIX shell arithmetic,
  interprocedural buffer access, distinct allocations, zero initialization,
  traps, incorrect source types, zero-length allocation, and f64 bit/NaN tests.
- R188 native integer/input regression: 88 passed.
- R182 optimizer and trap regression: 267 passed.
- R185 multi-function: 27 passed; R184 fallback: 56 passed; R186 source: 31;
  R187 source: 36; R181 native SIMD feature dispatch: passed.
- Native and full bootstrap passed with the updated authenticated `wide180`
  image and regenerated native driver receipts. Baseline ISA scanner passed
  for the native CLI and wide compiler.
- These checks are **bounded test evidence**, not a formal proof of source
  memory safety or a claim of whole-language completeness.
- QEMU CPU-model execution is not verified in this environment (QEMU absent).
  The included R189 runner is an opt-in matrix for machines with QEMU.

## Footprint and performance limitations

- Runtime buffer metadata is one length word (8 bytes) per mapping. Actual
  mapping size and kernel overhead are separate; mmap page rounding applies.
- Each byte access emits an explicit bound check; these operations have **not
  been benchmarked against equivalent C/Rust** with comparable checks.
- The new compiler bytes are not loaded as a runtime library by user programs;
  buffer logic is emitted only when requested. No general CPU-dispatch codegen
  for arbitrary Kru functions has been added in R189.

## Remaining architecture

Unified full-language wide typed HIR/SSA instead of verified fallback;
user-defined structs and aggregate SysV ABI; complete pointer/slice ownership
and memory management; array shape/type generality; true decimal `f64`
literals and rounding specification; typed FP conversions and standard library;
DWARF symbols and line mapping; incremental compilation; target-feature
multiversioning and demand-linked kernel selection; cross-CPU QEMU matrix; and
long-running numerical acceptance are all **unfinished**.

The language and compiler should not be represented as complete or faster
than mature peers based on this milestone.
