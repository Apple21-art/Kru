# R166 native binary64 square root

`f64_sqrt_bits` accepts a `u64` binary64 bit pattern and returns a `u64`
binary64 bit pattern. Typed HIR, SSA replay, and Machine preserve opcode 61.
The backend emits baseline x86-64 SSE2 `SQRTSD` using the caller's MXCSR
controls. It retains the operation when the result is unused so that the
instruction can still set status flags or raise an unmasked exception.

From the release root, run the intrinsic test and independent ledger check.

```sh
python3 tests/r166/sqrt_intrinsic.py --cli ./kru
python3 tools/development/rebuild_stages.py
```

The intrinsic test covers direct, fused, object/link and function-local
replay paths. It checks bit-exact results for ordinary roots, both signed
zeros, the minimum subnormal, positive infinity, a quiet NaN payload and
a negative operand. The Machine oracle compares result bits and complete
MXCSR across four rounding modes, FTZ and DAZ where supported, initial
sticky flags, and inputs including signaling NaNs. The checked-in
`intrinsic.json` records 18,560 comparisons, 34 fail-closed source and IR
checks, and 16 failed CLI builds that preserved their previous output.
For an unused result, the fused probe emits one extra register move. Both
forms execute `SQRTSD` and match the oracle.

A cold copy installed in a path containing spaces passed native bootstrap,
check, fast-build, build, object/link and typed function-local replay with
`cc`, `gcc`, `clang`, `as`, `ld`, `nasm`, `strip`, `objcopy`, `make`,
`python` and `python3` blocked on `PATH`. The generated programs ran, and
the ordinary build matched the explicitly linked image byte for byte.
The assembler and linker used by the MXCSR test build its independent
oracle. Ordinary Kru compilation uses the pinned native images.
