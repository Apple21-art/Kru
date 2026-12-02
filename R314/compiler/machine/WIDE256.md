# Kru R256 — CPU-adaptive bulk memory native lowering

The strict `ssa-wide-native` and `wide-native` paths now lower IR32 opcodes 64 (`fillbuf`) and 65 (`copybuf`) after typed, definite-assignment and CFG checks. Both return an `i32` count and trap with status 101 for invalid byte/count/buffer lifetimes. Nested zero-copy views and memmove-compatible overlap are supported. Missing CPU features never change semantics.

The runtime starts with the existing optional POPCNT, BMI1 and LZCNT probing and **only for programs using bulk operations** adds an AVX check: CPUID max leaf >= 7; CPUID.1 XSAVE/OSXSAVE/AVX; XGETBV(0) XMM/YMM (`XCR0 & 0x6 == 0x6`); then CPUID.7.0 AVX2 bit 5. AVX-512F additionally requires XCR0 bits 1,2,5,6,7 (`0xe6`) and CPUID.7.0 EBX bit 16. No AVX512BW is assumed: the ZMM implementation uses `vpbroadcastd` and `vmovdqu64` (AVX-512F only). CPUID.7 ERMS bit 9 selects enhanced REP bulk copies/fills on qualifying hosts, where it measured faster than the new vectors. The adaptive kernel retains 32-byte and 64-byte loop bodies and safe scalar tails, with conservative 256B/512B activation thresholds. On overlap with destination higher than source, copy uses backwards `rep movsb` with DF immediately restored. No writes/read beyond checked span.

`--baseline` removes AVX feature probes and vector code entirely. The binary is still freestanding Linux x86-64, with no LLVM/C/native runtime dependency. Repeated static bulk instructions share one helper each instead of duplicating ~300B in every call site. Caller-saved scratch and YMM/ZMM are restored to SSE-friendly state with `vzeroupper` before returning to legacy SSE instructions.

The new R256 suite uses explicit byte oracles, selected mature/baseline/staged IR32 differential checks, forced missing CPU features, simulated XCR0 denial, invalid-count traps and malformed IR rejection. It is *not* full general loop vectorization, full microarchitecture autotuning, FMA/VNNI adoption, or a language parity proof. The retirement gate remains red.

Run:

```sh
sh tools/development/rebuild_r256.sh
python3 tests/r256/test_avx_bulk.py
python3 tools/development/r256_retirement_gate.py  # returns nonzero as intended
```
