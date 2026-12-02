# Kru R312 compiler and standard library

R312 adds six pinned modules written in Kru and two changes to native compilation. The Machine allocator walks set bits in live and interference sets. The scalar SSA lowerer can reuse typed virtual registers for block-local values when unique numbering would exhaust the Machine wire format. Its PHI edge scheduler handles fan-out and cycles with a private scratch register. These changes operate in the production fused and standalone paths.

```sh
./kru build tests/r312/library_smoke.kru example
./example
echo $?  # 19 on success
./kru unified-check tests/r312/library_smoke.kru
sh tools/development/rebuild_r312.sh
sh tools/development/run_r312_checks.sh --full
python3 benchmarks/r312/suite.py benchmark.json --rounds 31
```

The kit targets Linux x86-64. Preserve Unix symlinks and executable modes when extracting. Choose fresh executable names. Development and full verification require Python 3, Perl, GNU binutils, GCC, Clang, and QEMU x86-64 user-mode emulation. Set KRU_BENCH_GCC, KRU_BENCH_CLANG or KRU_QEMU_X86_64 for nondefault installations. The benchmark's GNU ld control uses -z nosectionheader.

## Public library API

| Import after `use std::` | Functions | Contract |
|---|---|---|
| `bytes::ascii` | `lower`, `upper`, `hex_value` | Case conversion takes and returns u32 and preserves values outside the corresponding ASCII letter range. Hex decoding returns 0–15 for an ASCII hex digit and 16 for any other input. |
| `bytes::packing` | `le32`, `be32` | Four u32 arguments in input order. Assemble the low byte of each into a little- or big-endian u32. |
| `bytes::crc32` | `ieee_byte`, `castagnoli_byte` | Fold the low byte of the second u32 into a finalized running checksum. Start with zero and pass the prior return value to continue across chunks. |
| `math::u32::mean`, `math::u64::mean` | `floor`, `ceil`, `midpoint` | Exact two-input unsigned mean, with rounding down, up, or toward the first argument. The full domain is valid. |
| `math::u64::limb` | `mul_hi`, `add_carry`, `sub_borrow` | High half of the exact 64 × 64 product. The carry and borrow operations take two limbs and bit zero of the third argument. Each returns a 0 or 1 outgoing bit. |

```kru
use std::bytes::ascii as ascii;
use std::math::u64::limb as limb;

pub fn main()->i32 {
    assert_equal(ascii::hex_value(70u32), 15u32);
    assert_equal(limb::mul_hi(18446744073709551615u64, 2u64), 1u64);
    ret 19;
}
```

## Compiler scope

The existing forward-interval allocator remains available. When a typed scalar function exceeds unique numbering and has live PHIs or a backedge, the new fallback gives permanent slots to parameters, PHIs, values read by PHIs, and values that escape a basic block. Within a block it reuses a same-type slot only after its previous last use. Separate temporary registers serve calls and parallel PHI transfers. The 254-slot limit and 511 lowered records per function still apply. Paired-call lane adjacency and arbitrary whole-function live-range splitting are outside this new fallback. Wide ownership, floating-point, debug and bootstrap paths have their existing capabilities. The legacy retirement gate remains blocked.

R312-Benchmarks.json contains the sources, flags, independent expected values and all timed samples. R312-Regression-Results.json and the coverage matrix describe the tests. The separate clean-extraction audit records the archive checksum and final release gate.
