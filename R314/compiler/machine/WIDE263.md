# Kru R263 — compact strict-native instruction selection

R263 adds a real, native x86-64 machine-encoding selection pass to the strict
IR32 wide backend (`compiler/machine/wide246_native_ir32.S`).

- Virtual slot IDs 0..15 (8-byte slots with offsets 0..120) emit signed **disp8**
  addressing for scalar loads, stores and integer memory operands. IDs 16 and
  above retain disp32. No 32-bit IR register is truncated or rejected by the
  new selection logic.
- Verified scalar `CONST` instructions emit direct memory-immediate stores:
  REX.B + `C7 /0` (32-bit) or REX.W+B + `C7 /0` (64-bit sign-extended imm32).
  This matches the previous `mov rax, signext32` + memory store. Zero uses
  `xor eax,eax` plus the existing type-checked store path.
- This is CPU-baseline-only instruction selection and does not override the
  R255-R257 optional CPUID/XGETBV gating or R256 enhanced-REP/AVX kernels.

For supported, CPU-safe IR32 programs, code generation is observably equivalent
but commonly more compact. Test with `python3 tests/r263/test_native_encoding.py`.
For R262 executable-to-executable differential testing set
`KRU_R262_REFERENCE=/path/to/original/R262/kru-wide180`.
The separate benchmark under `benchmarks/r263/compare_encoding.py` also needs
that exact untouched reference.

**Limits not fixed:** source HIR/CFG still has 16-bit record/identifier
assumptions and a 32,767-record-per-function cap. General register allocation,
nominal aggregate lowering, SysV aggregate/FFI ABI, full ownership semantics,
DWARF parity, multiversioned general-loop vectorization, and self-hosting remain
unverified. The legacy compiler must not be removed.
