# Kru R262 — IR32 Compatibility Import Preflight and Output-Arena Safety

**Date:** 2026-11-17  
**Source baseline:** R261 compact + full native release kits  
**Status:** Verified incremental native compiler release. **Not complete Kru v1.**  
**Legacy retirement:** Blocked intentionally.

## Engineering finding

The pre-R262 `r242_import_ir32` path converts a `KRMIR242`/`KRMTYP42` packet into the legacy `KRMAC178`/`KRMTYP78` layout by writing directly into the configured `outbuf` arena. It checked the resulting size against `MAX_INPUT` **after** conversion and had no up-front `MAX_OUTPUT` bound. Under asymmetric resource profiles, e.g. 16 MiB input and 8 MiB output, a structurally valid ~9.5 MiB IR32 packet could cause writes beyond the declared 8 MiB output workspace. The original R261 compiler accepted the constructed input (exit 0), even though it exceeded the workspace; whether and where adjacent memory gets overwritten depends on arena layout. This is a genuine resource-boundary bug, **not** evidence that an exploitable control-flow hijack was demonstrated.

The strict `ssa-wide-native` path is distinct from this compatibility importer; the old production compiler's behavior still matters for upgrade safety and for any users importing low-numbered IR32 packets.

## Native fix

File: `compiler/machine/wide242_ir32.S` (freestanding GNU x86-64 assembly; no new runtime dependencies).

1. Before the first destination store, if raw input exceeds the selected output arena, independently walk the checked typed-function metadata to determine the **exact converted output length** using 64-bit arithmetic.
2. Validate type magic and counts, every typed-function span and 1..65535 register-count bound, and any optional string-trailer header and exact ending position. Reject packets larger than `MAX_OUTPUT` or `MAX_INPUT` before materializing bytes.
3. Preserve all later semantic checks and the original final conversion-length verification. No output ELF is published on failure.
4. Keep the fast path when `raw_input_bytes <= MAX_OUTPUT`. The original compatibility format is strictly smaller: header sizes are equal; each function directory changes 16 → 8 bytes, each record 20 → 12 bytes, and each typed-function entry `(22 + registers)` → `(20 + registers)`. The optional string trailer is unchanged. Every copied span remains bounded by the input parser. Consequently, a source packet already inside the output cap cannot cause a larger converted buffer. This skips unnecessary type-table rescanning for ordinary inputs.

**Exact sizing rule:** `32 + 8*functions + 12*records + Σ(20 + function_reg_count) + (12+string_length if present)`.

This fix addresses a compatibility importer precondition. It does not expand the 32,767-source-record per-function limit or validate all possible Machine/IR features.

## Focused reproducible tests

`python3 tests/r262/test_ir32_import_preflight.py` passes **685 assertions**. The harness assembles and links three independent native compiler profiles (4 MiB in/8 MiB out; 16 MiB in/8 MiB out; 16 MiB in/16 MiB out), without C/LLVM/Python in the compiler or generated executable. The tests cover:

- A minimally valid packet across all three profiles, plus direct source→IR32 and strict wide-native source compilation.
- 127-function large typed packets that remain below the 8 MiB bound.
- **Exactly 8,388,608 converted bytes accepted**, checked against a roomy build.
- **8,388,609 converted bytes rejected** on the 8 MiB output profile with a specific capacity error and no ELF. The same packet is accepted with 16 MiB output.
- A roughly 9.5 MB hostile packet rejected before output writes under the asymmetric budget, and rejected for excessive raw input under the 4 MiB input budget.
- Invalid typed header, short type/table data, incorrect trailer size and magic, zero register count, and zero-function count—all fail without executable publication.
- 320 deterministic packet mutations (640 acceptance/crash/nonpublication assertions); no observed compiler crashes and no output publication on rejected mutations.

The prepatch R261 compiler with 16 MiB input/8 MiB output was also exercised separately on the oversized packet and returned success, reproducing the missing bound. The patched compiler rejects it with `configured emitted-output budget exhausted`.

## Inherited regressions

On the final R262 native source, the following **24 inherited Python test scripts** were run and passed: R242 (1), R243 (1), R244 (2), R245 (1), R246 (1), R247 (1), R248 (1), R249 (1), R250 (1), R251 (1), R252 (2), R253 SSA identity (1), R254 IEEE (1), R255 CPU features (1), R256 adaptive bulk operations (1), R257 dispatch (1), R258 (2), R259 (1), R260 (2), R261 (1). Some include hundreds or thousands of source/differential tests. The **standalone R253 3,200-mutation fuzz script was not rerun to completion** during this work; R262's focused mutation run and the inherited R252/R256 mutation checks ran successfully. Do not count historical mutation results as a fresh R262 run.

The R262 retirement gate reruns selected current and inherited checks then returns exit code **1 intentionally**: aggregate-aware source HIR/SSA, general spilling, full FFI and aggregate ABI, ownership/unwinding, DWARF parity, general loop vectorization, cross-generation CPU emulation, and native self-hosting remain unverified. The `kru build` production path remains unchanged. No legacy code was deleted.

## Performance and footprint

- Native compiler executable: **131,792 bytes**, the same on-disk size as R261 with the default profile.
- Public CLI executable: **44,920 bytes**.
- The fast path adds only a size comparison for ordinary IR32 imports. The full O(functions) preflight is taken **only** when the input exceeds the output capacity.
- `benchmarks/r262/compare_import.py` includes an untouched R261 native reference and runs 40 interleaved, 5-warmup measurements per release on identical IR32 packets. The test generated byte-identical ELFs on all measured cases. Example median samples for 1/128/1000 helper functions were approximately 0.637→0.702, 0.732→0.763, and 1.841→1.755 ms (R261→R262), respectively. Those sub-millisecond differences are host-noise sensitive and do not demonstrate a general performance improvement or regression.
- The patch is not a general source optimization, a reduction in language-level memory consumption, or an automatic SIMD pass.

## Rebuild and check

```sh
sh tools/development/rebuild_r262.sh
python3 tests/r262/test_ir32_import_preflight.py
python3 tools/development/r262_retirement_gate.py   # expected exit 1: retirement blocked
python3 benchmarks/r262/compare_import.py
```

All native compilation and generated program execution remain x86-64 assembly and Linux syscalls; the Python scripts are test and packaging tools only. For complete wide-language replacement, continue with aggregate-aware HIR/SSA and audited widening of the source CFG/verifier/dominance/allocator record indices instead of incrementing a single 16-bit limit constant.
