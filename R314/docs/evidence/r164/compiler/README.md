# R164 compiler audit and repairs

Production source was held stable at SSA SHA256
`15c8febf5ea29ef1038df97bd0b24302a6aefa767eacdd257d2cddfc1c236c11`.
`checkpoint.json` records all five compiler source hashes and private image
hashes; `checkpoint.diff` is the exact production source delta against the
immutable R163 baseline. Root owns release pins, image freezing and CLI checks.

The new opcode is binary, unsigned and nontrapping: both independent operands
and the destination require exact u64 tags. Its reserved immediate is zero.
The source parser requires exactly two arguments and reserves the exact name.
Both scalar and local161 validation paths reject unknown or undefined uses.
Generic SSA construction, dominance verification, reverse-use indexing, demand
and Machine liveness process both operands; explicit pure-operation and inliner
classification includes opcode 60. Exact CSE additionally requires matching
opcode, ordered SSA operands, type and dominance. Integer constant/algebra
passes do not reinterpret opcode 60 as the low product. Native lowering captures
both operands before writing the destination and uses reserved RAX, RCX and RDX.
RDX is excluded from both allocator banks; incoming SysV arguments have already
been staged. There is no new production host/runtime dependency.

Two existing compiler failures exposed by actual math source composition were
reproduced and repaired without relaxing verifiers:

* A pair-return function with PHI edge trampolines previously received an
  unreachable scalar CONST0/RET epilogue. The backend correctly rejected its
  mismatch with the declared two-GPR ABI. The replacement epilogue initializes
  two private, distinct registers with exactly the declared result tags and
  emits RET2. The original retained complex source now compiles and executes.
* A typed HIR unit can fit the old aggregate 511-node envelope yet expand beyond
  511 Machine records after call/PHI staging. Lowering now reserves the exact
  existing 32768-byte private buffer including the largest typed trailer,
  retains the 511-record limit for each function, and selects the existing
  KRMAC161 envelope when aggregate records exceed 511. Actual full-domain mod
  source expands 466 HIR records to605 Machine records; ordinary integer source
  also covers307 HIR to538 Machine records. Neither needs artificial source
  padding or a changed frontend carrier threshold.

Fresh verification commands, all successful:

```sh
python3 tests/r164/intrinsic.py --red
python3 tests/r164/intrinsic.py --cases 1024
python3 tests/r164/intrinsic_audit.py --no-build
python3 tests/r164/phi.py --no-build
python3 tests/r164/capacity.py --no-build
python3 tests/r161/ssa_capacity.py --stage "$PWD/build/r164-wide/ssa37.elf"
python3 tests/r161/ssa_semantics.py --stage "$PWD/build/r164-wide/ssa37.elf" --onepass "$PWD/build/r164-wide/ssa-onepass.elf"
python3 tests/r161/ssa_boundaries.py --stage "$PWD/build/r164-wide/ssa37.elf" --onepass "$PWD/build/r164-wide/ssa-onepass.elf" --evidence docs/evidence/r164/compiler/ssa-boundaries.json
python3 tests/r163/ssa_regression.py --stage "$PWD/build/r164-wide/ssa37.elf" --onepass "$PWD/build/r164-wide/ssa-onepass.elf" --skip-source
```

`intrinsic_build.py` builds the three private stages and the native fused driver.
The SSA-only onepass image used by the inherited suites is built from the same
source with `.set KRU_FUSED_ONEPASS,1` and the existing dedicated SSA BSS section
transformation, assembled/linked by development binutils. It does not replace
release pins. The R163 test's fresh report is copied to `ssa-regression.json`
here, preserving historical evidence files. Its source-parity section is
explicitly skipped; source execution is covered by the R164 and number suites.

The extended intrinsic run (`--cases 1024`) and companion suites execute 2338 native programs: 2290 bigint-oracle cases, 36 structural and
register-pressure/mutable-wire cases, 8 pair-PHI cases and 4 capacity cases.
Intrinsic negatives cover 13 source and 41 wire contracts; capacity adds 2 wire
negatives. The pair suite covers all 16 declared low/high scalar tag combinations,
legacy and local161 carriers, fused and standalone flows, and the original
complex reproduction. Graph tests assert both exact reverse uses for six new
SSA nodes and observe verified duplicate-product CSE. Mutable Machine tests
exercise dst==A and dst==B directly. Large-carrier pressure tests keep eight
arguments live across a call and include spills. Inherited boundary tests cover
256 functions, 65535 aggregate records, 511 records per function, late global calls,
192 receipt mutations and 192 HIR mutations; reused-state regression compares
420 mutations and poisons every reused core byte, with seven red reset mutants.

Fresh frozen-R163 controls also reject the pair-PHI source (backend status 2,
zero output) and ordinary307 HIR-record capacity source (SSA status 1, zero
output). These controls distinguish pre-existing compiler limitations from the
new intrinsic and prove the regression harness catches both repairs.

No performance result is asserted by these compiler checks.

The integrated R164 group also passed a separate 192-random-pair intrinsic run (626 executions). Final extended evidence uses 1024 pairs; the integrated log is preserved separately.
