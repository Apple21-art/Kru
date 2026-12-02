# R255: runtime ISA multiversioning for the strict SSA-wide native backend

The strict `ssa-wide-native` and raw `wide-native` paths now generate a
self-contained Linux x86-64 PIE with both accelerated and baseline code for
used scalar bit-count operations. This is **runtime** selection, not build-host
instruction selection. There is no AVX dependence or self-modifying code.

* POPCNT (`popcnt32`, `popcnt64`): `CPUID.1:ECX[23]`, bit 0 of cached flags.
* BMI1 (`ctz32`, `ctz64`): `CPUID.7.0:EBX[3]` after max-leaf check, bit 1.
* ABM/LZCNT (`clz32`, `clz64`): `CPUID.80000001:ECX[5]` after extended max-leaf check, bit 2.

Only the CPUID leaves required by *actually encountered* bit-count opcode
families are probed. Each generated ELF allocates eight extra bytes in its
existing anonymous read/write runtime mmap, then increments its logical slot
base by eight bytes; `[r13-8]` caches the CPUID results once before `main`.
The slot bank, recursive frames, buffer descriptors, and old ABI remain
unchanged. The feature probing code restores RBX, and the cached flags are
never placed in executable writable memory. Unsupported instructions are
never executed on CPUs without their advertised bits.

The code emitter uses a small call-free `R255` inline path when there is one
static use. Larger portable POPCNT SWAR bodies and repeated CTZ/CLZ operations
are conditionally shared with a `CALL` when it is size-advantageous.
`--baseline` disables **all** R255 CPU dispatch and preserves the R254 binary
byte-for-byte on the tested source cases. Both public CLI commands accept it:

```sh
./kru ssa-wide-native program.kru program.elf
./kru ssa-wide-native program.kru portable.elf --baseline
./kru wide-native transport.krir32 transport.elf --baseline
```

This release is *not* complete per-CPU vectorization. The mature scalar/loop
compiler already has separate SSE2-era loop/vector dispatch mechanisms; they
are not silently inherited by the strict IR32 replacement. AVX2, AVX-512,
FMA, VNNI, ARM/NEON/SVE, operating-system XSAVE/XGETBV guarding, CPU-aware
loop multiversioning, full aggregate ABI and general register spilling are
**not** provided by this change. Do not advertise universal feature parity.

Correctness tests use normal host execution, explicitly requested baseline
ELFs, and **test-only** patching of emitted CPUID OR instructions to emulate
feature combinations on a feature-rich host. This is not a substitute for
actual QEMU/old-CPU execution. Normal release output is never rewritten at
runtime. A generated non-bitcount ELF has no CPUID stub or added prefix.

`python3 tests/r255/test_adaptive_cpu.py` is the focused suite.
`python3 benchmarks/r255/cpu_adaptive.py` measures run speed and size.
`python3 tools/development/r255_retirement_gate.py` remains red.
