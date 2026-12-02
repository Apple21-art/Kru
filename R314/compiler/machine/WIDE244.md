# Kru R244 — Native wide-CFG SSA memoization

## Exact failure repaired

R243 used a 32-bit SSA memo key that reserved bit 30 for an exit-definition
namespace, bit 31 for a memory token, and also encoded `local_record << 16`.
For `local_record >= 16384`, bit 30 is part of a **legitimate local record**.
A block exit lookup can therefore alias a different record-entry lookup.
In a 16,513-record branch program the SSA graph could select an assignment
from record 16507 as a definition for the previous record 16506. The
independent dominance verifier correctly rejected this as a future use.

## R244 implementation

The native compiler retains the 12-byte hash-table entry (`u64 key`, `u32
SSA ID`) and its existing 1.5-MiB table capacity. Rather than adding a
fixed side table or doubling the memo footprint, it encodes:

| Bits | Meaning |
|---|---|
| 0–16 | 17-bit source identifier, including the internal memory token 65536 |
| 17–31 | 15-bit function-local record index (0–32767) |
| 32 | exit-definition namespace (0 = entry; 1 = block exit) |
| 33–63 | 31-bit function epoch, preventing cross-function reuse |

The old `r223_lookup` and `r229_find_exit` now use the same 64-bit keyed
hash/probe contract. Collision resolution validates the full key. An epoch
mismatch is treated as an empty slot; a same-epoch key mismatch probes the
next slot. The synthetic memory token is distinct from user value 65535.

This fixes the collision without increasing fixed SSA hash table memory or
changing the on-disk compiler size. It is not a full wide-register migration:
the current Machine records and many native tables still use u16 IDs.

## Compilation policy

Explicit `--ssa-cfg` runs the verified CFG SSA path through the current
32,767-record limit, including multi-block functions previously rejected.
In paired compiler-launch measurements, that route is often slower than the
legacy path for huge linear arithmetic bodies with a short branch tail.
The ordinary `kru build` path therefore retains the R243 source retry for
>16,383-record CFG inputs. It is a cost policy, **not** an SSA correctness
restriction. Unrecognized or over-budget cases still fail cleanly or use the
previously verified legacy fallback; no half-generated ELF is published.

## Reproduction

```sh
sh tools/development/rebuild_r244.sh
python3 tests/r244/test_wide_cfg.py
python3 tests/r244/test_allocator_parity.py
python3 benchmarks/r244/measure.py
./kru ssa-cfg-build large.kru large.elf
```

## What R244 did not finish

- The legacy `KRMAC178` packet remains limited to 65,535 total records;
  functions are limited to 32,767 records and u16 virtual value IDs.
- The `KRMIR242` format carries 32-bit IDs, but the verifier/lowering still
  checks and narrows them to legacy limits.
- Unrestricted graph-coloring, generalized SIMD, aggregate FFI, self-hosting,
  ARM64/GPU, and advanced multiversioning are not part of this release.
