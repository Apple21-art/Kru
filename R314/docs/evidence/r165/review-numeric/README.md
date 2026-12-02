# Independent R165 numerical source review

Verdict: no critical or important defect found in the reviewed changes. This is
an independent source review and a focused adversarial probe set, not an
all-input numerical proof or a performance qualification. Production sources,
pins, headers, and tests were not edited by this reviewer. The only repository
additions are this directory.

The review compared the R165 source with the immutable R164 baseline, then ran
`probe.py`. The probe does not invoke the implementation owners' test entrypoints.
It constructs its own typed Machine packets, one-operation SSE2 assembly oracle,
integer exponent/class sweep, compact reflectors, scalar Kahan schedule, and
full-span overlap cases. It uses `tests/r165/complex_support.py` solely to compile
and load native helper entries through the pair-register ABI; that adapter does
not supply expected numerical values. Temporary observer objects are development
artifacts, and no C/LLVM numerical production implementation is introduced.

## Observed checks

All checks below passed; the full structured record is `results.json`, with
successful execution output in `run.log`.

| Area | Focused independent evidence |
|---|---|
| Direct SSE2 operand encoding | 192 independently generated packets and 3,840 native result/complete-MXCSR checks against a separate one-operation SSE2 oracle and integer checksum |
| Physical banks | All ten allocated physical GPRs, RDI/R8/R9/R10/R11 and RBX/R12/R13/R14/R15, observed as sources to **both** XMM0 and XMM1 |
| Spill forms and aliases | 112 direct spilled-LHS loads observed; spilled RHS memory arithmetic observed for all four operations; separate destination, dst=a, dst=b, and dst=a=b |
| Forwarding/rematerialization | Eight new instruction sequences, 8,192 native comparisons; every one of 64 incoming masked sticky-flag patterns crossed with all 16 rounding/FTZ/DAZ controls; prior result on either operand, constant rematerialization, shared spill/self operands |
| Larger spill displacement | Eight packets, 128 native comparisons; direct floating operands reached negative frame displacement 424 bytes, beyond the signed-disp8 range, with mutable spilled destinations |
| Integer splitter | 306 exact split reconstructions around rounding ties/carries at separated high-part grids; 1,848 native TwoProducts checked against exact rational multiplication, including signs and zero product bits |
| Component preparation | 20,460 normal preparations covering **all 2,046 finite normal exponents**, both signs, five mantissa patterns; 306 subnormal checks covering all 52 leading-bit positions |
| `scalbn` | 14,372 checks against independently rounded power-of-two scaling, including every finite normal exponent, both fast-path boundaries, underflow/overflow, subnormal inputs, and extreme signed-i64 counts |
| QR finite scanner | 49,152 direct private-helper probes: every 11-bit exponent, both signs, four fraction classes, both packed lanes and the scalar odd tail; complete MXCSR unchanged, including signaling NaNs |
| QR finite bounds | 55 protected-page scanner checks, including a zero count on an inaccessible page and lengths 1..9 ending exactly at a guard page |
| QR panel/tail/identity | 182 separately constructed compact-reflector inputs over every 1<=n<=m<=13, mixed zero tau and signed-zero tails; thin-Q bytes match both R164 and an independent Python scalar Kahan schedule that explicitly traverses the skipped columns |
| QR public contracts | Eight full-declared-span alias/atomicity checks across all four exports; one factor arithmetic-range failure leaves both numerical outputs unchanged; three logical-count scans ignore nonfinite capacity-tail payloads |
| QR source and ISA | GNU as/strip reconstruction exactly matches the frozen object; observed XMM instruction mnemonics are baseline SSE/SSE2, with no VEX/FMA instruction |

Machine checks compare all MXCSR bits under masked exceptions. The directed
source-helper numerical checks use the maintained round-to-nearest, gradual
underflow profile. Their exact-rational/power-of-two oracles are separate from
the baseline differential. The numerical source optimization can remove an
otherwise raised splitter inexact flag, as already disclosed by the owner;
the backend-only changes preserve complete observed MXCSR.

## Source reasoning

`compiler/machine/machine37.S:1799` captures the left operand into XMM0 before
any constant rematerialization for the right operand. Direct GPR/spill loads do
not change runtime RAX, so leaving `last_rax` valid is correct. Constant loads
retain the existing `load_value` bookkeeping. An RHS spill is consumed using its
canonical slot even when that vreg also names the forwarded RAX value; those
values agree before destination publication. `global_put` executes only after
both operands and the result have been consumed. No XMM value is assumed live
across a record, branch, or call.

The allocated source REX bit mapping is correct for both banks: their color-zero
register is low and their other four registers are extended. Moving the old
source REX.R bit to MOVQ's source REX.B bit, then selecting the low register code,
encodes the ten observed physical registers correctly. The spill path uses the
same checked slot map and negative disp32 emitter as the existing backend. New
emitted floating instructions remain MOVQ/MOVSD and ADD/SUB/MUL/DIVSD, with the
same scalar operand order and no contraction.

`stdlib/math/cx164.kru` calls the bit splitter only on normalized finite values
in [1,2) by magnitude, or signed zero. Adding 2^26 and clearing the lower 27
encoding bits rounds the high part to 26 significant bits; a carry to exactly
2 is safe. Exact subtraction reconstructs a low part with at most 27
significant bits. This preserves the Dekker product/residual construction's
split-width conditions and keeps its intermediates normal or exact zero. The
new `prepare` produces the same exact unit and integer exponent used by `dot`;
the reused components and extracted `dot2` retain the compensated alignment and
addition sequence. Public callers check finiteness before this internal domain
is used.

`stdlib/math/real160/scaling.kru` clamps the caller's i64 count before adding the
finite exponent, so the new integer sum cannot overflow. A nonzero input
exponent and a target in 1..2046 identify exactly the normal-to-normal case;
editing only the exponent field is exact. Zero, nonfinite, subnormal input,
subnormal result, and overflow paths retain the prior implementation.

In `runtime/science164/kru_science164.S`, factor sets both matrix strides before
entering the shared update. Each packed lane receives the same increasing-row
Kahan sequence and the same tau multiplication/update as its scalar column.
The four-column load/store path requires P-j>=4, and the scalar path handles the
remaining zero to three columns. Both paths bypass tail dereferences when
m-k-1 is zero. No horizontal reduction or fused operation is introduced.
Finite multiplication's operand commutativity makes the packed lane's loaded
matrix-value/reflector order equivalent on the accepted finite domain; arithmetic
nonfinites are rejected before public output commit.

Reverse thin-Q starts from identity. Before Hk, each column j<k has support
strictly above row k; later reflectors cannot change that support. Its entire
active portion is consequently +0, and the old round-to-nearest scalar dot and
updates leave those entries +0. Skipping those columns therefore preserves the
returned bits, including the directed signed-zero cases. Factor, apply and
solve do not use this identity shortcut.

The finite mask is 0x7ff0000000000000 per 64-bit lane. After PAND/PCMPEQD,
PMOVMSKB bits 4..7 and 12..15 describe only the high 32-bit comparisons;
`test 0xf0f0` correctly ignores the always-equal masked low words. The pair loop
requires two logical elements, uses an unaligned load, and leaves at most one
element to the scalar check. The mask itself is 16-byte aligned. No FP operation
is used, so a signaling NaN cannot change MXCSR in the private scan.

All span/capacity/alias checks still precede input scanning and numerical work.
The sole output commits still follow finite result checks. Full declared output
and workspace capacities continue to participate in alias validation. The
assembly entry save/restore and frame allocation are unchanged: six pushes plus
520 bytes give 568 bytes below entry RSP, with at most one leaf-helper return
address extending that to 576. New XMM8 use is caller-saved under SysV.

## Reviewed identities and reproduction

| Source | SHA-256 |
|---|---|
| `compiler/machine/machine37.S` | `8588a5996ddc898c8436be71216b09acd724fec78cbab95cb4b8d66266eb87b6` |
| `stdlib/math/cx164.kru` | `ef0bd8a6cc430c44b640abc6237d0f5ff492b21b48d938f712df51fa331db099` |
| `stdlib/math/real160/scaling.kru` | `645d5ae9aec065b9a5749bfeaaaa9102c4f509736765038da93c7ec390d59f7a` |
| `runtime/science164/kru_science164.S` | `5c4bc7148efe842ef59be0d7aaa63423ed1b87f2257b1cf13eef8f82ffd73429` |
| `include/kru_science164.h` | `171249eb44ab7a9af98720537e141460149ddf693d94a29c16f9e08fb49e3b27` |

Independently built Machine backend:
`b7c34e2198a8bc32a7f664c4e51e4a4426c471dcc59bae56bea9ad91b22a18c5`,
which also matches the current candidate production backend. Reproduced QR
object: `9a17b737ec3a0fe8de4037b2142fccd253aa18316449dd66a6888bab844da08f`.
The run checks the five source hashes again at completion to reject an unnoticed
mid-run source change.

From the candidate root:

```sh
PATH=/workspace/scratch/b6c22ab17477/dev-tools160/bin:$PATH \
  python3 docs/evidence/r165/review-numeric/probe.py
```

Only GNU as/ld/strip/objdump, the development C driver for an assembly observer,
and Python standard-library arithmetic are used by this new probe. The existing
native-helper adapter uses the candidate frontend and the independently rebuilt
backend. No owner qualification suite or timing benchmark was rerun. This review
does not cover the importer, release packaging, performance ratios, or universal
accuracy claims. The recorded Clang SIGBUS qualification limitation remains an
integration/reporting limitation and is not erased or recharacterized here.
