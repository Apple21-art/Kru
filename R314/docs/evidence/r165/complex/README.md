# R165 complex and general SSE2 emission

The 17 public complex operations, finite-input numerical profile, per-component
normalization, two-GPR pair ABI, compensated addition order, and full-range
fallback remain as documented in R164. There is no naive ordinary-input fast
formula, FMA, AVX requirement, C/LLVM production kernel, or function-name rule.

The actual C11 observer was built with `-ffp-contract=off`. Its disassembly in
`peer-disassembly.txt`, counted in `peer-inspection.json`, contains four separate
multiply and two add/subtract instructions in `ref_mul`, and no fused multiply
add in either `ref_mul` or its linked `__divdc3`. Thus missing FMA does not explain
the previous comparison gap. Kru performs scaled compensated arithmetic and
many source helper calls; the C11 ordinary multiplication path does six scalar
arithmetic operations and has a different extreme-range/accuracy contract.

## Implemented changes

* `prod` splits normalized binary64 encodings with integer rounding/masking.
  Its 26-bit high and at-most-27-bit low parts retain Dekker's exact residual
  construction, with the original arithmetic order. The emitted scalar floating
  instruction count falls from 17 to 11. Zero/sign and split tie boundaries
  have explicit native exact-rational checks. No implicit floating contraction.
* `mul`, `div`, and `abs2` prepare each input component once and reuse the exact
  normalized value and integer exponent. In particular division prepares four
  components instead of normalizing twelve operand occurrences. `dot2` retains
  the original product alignment and compensated sum. The old `dot` helper
  remains available for its finite-input domain.
* `exponent` handles normal finite inputs without calling `ilogb`. `prepare`
  forms normal units with integer bits and retains the old subnormal helper.
* `real160::scaling::scalbn` edits the exponent for finite normal-to-normal
  scaling. It clamps the requested exponent before integer addition; all
  subnormal, underflow, overflow, signed-zero, and nonfinite cases retain the
  maintained fallback. The fast path neither rounds nor overflows an integer.
* General Machine opcodes 44..47 load exact payloads straight from allocated
  GPRs or stack slots into XMM, and fold spilled right operands into scalar
  SSE2 arithmetic. Both operands are captured before publishing a mutable
  destination. No XMM value is cached across records, calls, or CFG edges;
  neither operand order nor arithmetic order changes. Wire formats, typed
  carriers, register allocation, calling conventions, and MXCSR are unchanged.

## Executed checks before pin integration

`regression.json` records 47,580 actual-native bit-for-bit comparisons against
the immutable R164 CLI over its complete 4,758-pair corpus, plus 23,844 exact
TwoProducts, 10,312 exact component preparations (including every subnormal
leading-bit position), and 23,207 scalbn differential cases. All passed.

`accuracy.json` extends the exact-Fraction / 180-decimal-digit oracle to 8,374
input pairs with a new seed, exact/near cancellation, and splitter boundaries.
It records 83,726 arithmetic/magnitude calls, no range/classification failures,
and at most two component ULPs in this corpus. Largest division normwise error
is 1.141123 units, within the maintained empirical bound of four. These are
regression observations, not universal correct-rounding/componentwise bounds.
`contract.json` records the maintained 2,488 payload/domain/normalization/ABI
checks, all passing.

`machine.json` records 6,000 typed-wire cases covering mutable destination
aliases, twelve live parameters and spills, loops, joins, scalar and pair calls.
Each compares result bits **and complete MXCSR** with R164 under all rounding
directions, FTZ/DAZ, and preexisting masked exception flags. Malformed carrier
witnesses fail atomically; repeated emission is byte deterministic. The four
candidate native fixtures shrink by 93, 104, 148 and 131 bytes respectively.
The standalone development backend is 37,584 bytes, identical in file size to
R164 (page/section alignment absorbs the implementation growth).

The maintained R132 suite passes 200 native bit-exact SSE2 results against GCC
at O0/O2/O3, with zero oracle disagreements; its malformed cases also pass.
The existing R131 suite passes 24 SSE/SSE pair ABI executables and 30 malformed
wire rejections. R124 passes 60 typed scalar-width and 200 spilled/full-width
pair cases, plus 16 rejection cases. `ir-fuzz.json` records 900 non-crash,
fail-closed mutation checks across typed HIR/SSA/Machine, with zero failures.

The supplied development Clang executable currently exits with SIGBUS even on
`--version`; its failed attempt is recorded in `qualification.json`. The R132
result explicitly lists GCC only. This is a development-environment limitation,
not a two-compiler qualification claim.

Backend-only changes preserve every compared MXCSR bit. Source arithmetic
retains the existing profile allowing raised scalar exception flags. Removing
redundant splitter operations can remove an otherwise raised inexact flag;
control bits are never changed. Numerical correctness is specified for RN and
gradual underflow, as before.

## Reproduction and serial timing

```sh
python3 tests/r165/complex_build.py
export KRU_COMPLEX165_MACHINE="$PWD/build/r165-complex/machine37.elf"
python3 tests/r165/complex_structure.py --direct-sse2
python3 tests/r165/complex_regression.py
python3 tests/r165/complex_accuracy.py
python3 tests/r165/complex_contract.py
python3 tests/r165/complex_machine.py
```

Unset the backend variable after root pin integration to validate actual
`kru fast-build` source output. The development backend build never changes
production image pins. Existing exact bit/profile evidence remains valid only
for the recorded source/backend hashes; root performs release reconstruction
and serial qualification separately.

`tests/r165/complex_bench.py` supplies rotating R165/R164/C11 samples using the
same assembly loop and actual module entries; source compilation and Python
oracles are excluded. Inputs, compiler flags, checksums and image hashes are
reported. Run timing only after all other qualification workers stop:

```sh
python3 tests/r165/complex_bench.py --iterations 1000000 --repeats 7
```

No speed ratio is claimed here before those serial samples exist, and no claim
is made that the large R164/C11 gap has disappeared. Root owns final timings,
production freeze/reconstruction, and report integration.
