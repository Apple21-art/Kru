# Kru R313 strict division, native frame optimization and CRC library

On Linux x86-64, extract the complete ZIP with Unix symlinks and executable modes. Use a fresh output filename. The example verifies the full IEEE CRC of two concatenated chunks and exits with status 19.

```sh
./kru build --speed tests/r313/combine.kru checksum-demo
./checksum-demo
echo $?
```

## Strict unsigned division

```sh
./kru cfg-native tests/r313/u64_div.kru div-native.elf
./div-native.elf
echo $?  # 19
./kru cfg-native tests/r313/u64_div.kru div-stack.elf --stack-only
./div-stack.elf
echo $?  # 19
```

Both commands accept a runtime u64 numerator and denominator and generate an unsigned quotient. Zero exits with status 101 and emits the mature integer diagnostic, including when the quotient is unused. Both operands and the destination must have the u64 type. The same lowering accepts validated IR32 opcode 35. See R313-Stage4-Stage5.json for the independent historical fixture results.

## Compiler

Use `--speed` immediately after `build`, `unified-build`, `fast-build`, `machine-build` or `fnir-build`. It uses the compact executable layout and enables the native Machine frame optimizations. Both fused and separate compilation use the same emitter. The compact and unflagged emitters remain available for archival byte comparisons. A source routed to the wide backend prints which code and layout it used.

On the compact scalar calling convention, a function containing a call allocates values to RBX and R12 through R15. These registers are disjoint from the six ABI argument registers. At entry the emitter can move live register inputs directly, load live incoming stack arguments from their positive frame offsets, and skip dead inputs. Its local frame reserves only colored spill slots. The allocation verifier checks their extents and interference. Framed leaves still stage inputs when the ABI and leaf register banks overlap. Eight-bit frame displacements cover offsets down to −128 inclusive. Deeper slots use a 32-bit displacement.

## Standard library

`std::bytes::ascii` uses unsigned range checks for case conversion and hex decoding. `std::bytes::crc32` computes the reflected IEEE and Castagnoli byte updates with shifts, XORs and ordinary integer multiplication. Both still consume the low eight bits of the byte argument and accept a previously finalized checksum.

Import `std::bytes::crc32::combine as c` for independent chunks. Calculate each chunk's CRC starting from zero, in its actual byte order.

| Function | Arguments | Result |
|---|---|---|
| `ieee`, `castagnoli` | left CRC (u32), right CRC (u32), right length in bytes (u64) | CRC of the concatenation. A zero length returns the left checksum. |
| `ieee_factor`, `castagnoli_factor` | right length in bytes (u64) | Reusable factor for that polynomial and length. |
| `ieee_apply`, `castagnoli_apply` | left CRC, right CRC, matching factor (all u32) | Same concatenation using the prepared factor. For an empty suffix, supply its CRC, zero. |

The combination functions do not read the original bytes. Exponentiation takes at most 64 length-bit steps. Applying a prepared factor takes at most 32 coefficient steps. The caller supplies the polynomial-matched factor, suffix CRC, and byte length.

## Reproduce

```sh
sh tools/development/rebuild_r313.sh
sh tools/development/run_r313_checks.sh --full
python3 benchmarks/r313/suite.py benchmark.json --rounds 31
python3 benchmarks/r313/combine.py combine-benchmark.json --rounds 31
```

The native compiler uses the shipped first-party images. Development verification uses Python 3, Perl, GNU binutils, GCC, Clang, zlib with its development headers and QEMU user-mode x86-64. Set `KRU_BENCH_CLANG`, `KRU_BENCH_GCC` or `KRU_QEMU_X86_64` to select a nondefault installation. Reports include the test domains, raw samples, compiler versions and remaining gaps. The full replacement backend and native self-hosting are still open.
