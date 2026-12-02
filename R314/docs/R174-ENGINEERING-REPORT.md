# Kru R174 experimental — compact production optimization passes

**Release date:** 2026-11-12  
**Target:** Linux x86-64, first-party syscall-only compiler  
**Baseline:** R173 experimental Working Kit

## Status and exact scope

R174 changes the **production typed-HIR optimizer**. It does **not** implement
all the outstanding language, debug, security, runtime or scientific-library
features. Both `kru build` and `kru fast-build` contain the two new
transformations, and normal compilation continues without any host toolchain.

The existing optimizer already includes bounded leaf/CFG inlining, loop
invariant motion, scalar-evolution reductions, R79/R82 modular identities,
R76 local CSE and verified SSA CSE/demand lowering. R174 adds a deliberately
smaller missing brick with one shared forward scan:

1. **Local typed constant propagation/folding** for i32/u32 modular add,
   subtract, bitwise AND/XOR/OR and provably exact small nonnegative
   multiplication; and for i32 signed `<` and equality. Inputs may be
   directly constructed constants or same-type copies. No new HIR records
   or virtual registers are introduced.
2. **Known-condition conditional edge specialization**: a BRZ with a
   proven zero or nonzero operand becomes an unconditional JUMP to its
   original taken target or original fallthrough, respectively. Both
   successors remain in the serialized stream; later CFG/SSA validation
   handles the reachable graph. Previously evaluated instructions stay in
   their original order. This is not a global branch-prediction or profile
   guided optimization.

Implementation: `compiler/ssa/r174_constfold.S`, integrated into
`compiler/ssa/ssa37.S` immediately after R79 simplification and before R76
local recomputation elimination. Two linear scans per bounded function are
required to mark control-flow barriers and compute/commit local facts. The
facts are intentionally **local to straight-line basic blocks**. Every
jump target and control fallthrough is a reset, as are calls, terminal
instructions and function entries. Unsupported opcodes kill the destination
fact. Facts never flow speculatively through CFG joins or loop backedges.

## Legality, effects and special values

- No DIV, remainder, checked shift, calls, native floating carriers, stores,
  volatile/memory effects or unknown opcode can be folded. A previously
  executed trap is never erased simply because a later branch is constant.
- Copies propagate facts only across **identical scalar type witnesses**.
  The R58 checked cast uses the same MOV opcode and is not optimized when
  types differ.
- The existing HIR CONST sign-extends an immediate32 to 64 bits. Some
  32-bit arithmetic leaves a zero-extended full register. To preserve exact
  intermediate and cast behavior, a computed result whose bit31 is set
  **does not replace** the original arithmetic operation. Its low-32
  constant may still be used for signed32 comparisons and zero testing.
- The inherited HIR multiplication opcode 4 has **full 64-bit intermediate
  behavior**, sometimes followed by a 32-bit truncation operation. R174
  folds it only when both known operands are nonnegative and the *exact*
  product fits in the nonnegative signed31 range. Other products keep the
  original producer. In particular, simply truncating a full-width product
  to 32 bits would be an unsound rewrite.
- The supported boolean-producing i32 comparisons produce 0/1 exactly.
  Signed `<` uses signed 32-bit order, including overflow-created negatives.
- The transformed HIR is revalidated, then CFG/dominance, SSA and typed PHIs
  are constructed and checked normally. Separate canonical SSA replay is
  checked against its serialized embedded HIR, not silently reoptimized.

No persistent cache, new optimization-level flag, stable 16-bit SSA IDs,
new semantic types or memory SSA are introduced. These transformations alone
are **not** a general-purpose optimization framework.

## Verification performed

- `python3 tests/r174/optimization.py`: **965** assertions combining
  positive executable cases in both CLI build paths, build/fast-build byte
  identity, transformations witnessed in serialized HIR, exact Python 32-bit
  arithmetic oracles, signed comparison oracles, overflow/cross-width cases,
  loop/CFG joins and preserved runtime traps.
- `python3 tests/r173/test_for173.py`: **86** paired source/execution/negative
  checks. `python3 tests/r173/fuzz_for173.py`: **360** deterministic executions
  against the independent Python range semantics.
- Inherited targeted source checks: R172 **37**, R171 **22** (including an
  updated true dynamic capacity case), R170 **228**, R169.1 **33**, R169
  multiplication **24** and diagnostic **18**.
- Inherited numerical/runtime suites: R171 **165,017** arithmetic assertions;
  R170 modular arithmetic **103,753**; R170 memory/I/O **60,018**; R172
  memory and narrow-integer **131,544**. These validate retained optional
  objects, not new compiler library APIs.
- R133 chained binary64 regressions: **128** cases. R76 old/new SSA
  differential oracle: **12** programs and **1,908** full-width execution
  calls. Standard-library tamper/rejection checks passed.
- `./kru native-bootstrap` and `python3 tools/development/rebuild_stages.py`
  reproduced **all five** maintained stage images from the source ledgers.
  R0/R1/R2 bootstrapping and recovery pins matched.

These are focused tests. There is no proof of correctness for arbitrary
programs, and the complete historical test collection has not been run.

## Real measured cost and benefit

**Code/footprint:** the standalone native SSA ELF remains **45,776 bytes**.
The SSA text grows **771 bytes**, BSS grows **1,024 bytes**, with no new
runtime module or IR field. The ordinary native CLI remains **35,720 bytes**.
The fused compiler ELF grows from **89,848** to **93,944 bytes**: a **4,096
byte file increase** caused by ELF page alignment after the 771-byte text
increase, not by 4KiB of extra executable instructions. R174 remains below
the existing two-48KiB R0 reconstruction chunk budget.

Paired timings: 90 randomized warm-cache pairs per source and command, one
serial compiler process per measurement, on sandbox **AMD EPYC 9V74**, not
Ryzen 9 9950X. Scope includes process launch and build; artifacts were
executed and compared after each build. A same-binary A/A control had a
paired median ratio of **0.991×**, illustrating measurement noise.

| Test | Command | R173 median | R174 median | R174/R173 paired median | Native ELF bytes R173→R174 |
| --- | --- | ---: | ---: | ---: | ---: |
| Dynamic loop | build | 3.633 ms | 3.686 ms | 1.004× | 667→667 |
| Dynamic loop | fast-build | 2.505 ms | 2.541 ms | 1.003× | 667→667 |
| Constant arithmetic | build | 3.643 ms | 3.612 ms | 0.984× | 673→626 |
| Constant arithmetic | fast-build | 2.545 ms | 2.497 ms | 1.002× | 673→626 |
| Call-heavy mixed constants | build | 4.175 ms | 4.061 ms | 0.978× | 1,270→855 |
| Call-heavy mixed constants | fast-build | 3.032 ms | 2.862 ms | 0.948× | 1,270→855 |

Raw pair timings, randomized run order, input sources, output hashes,
binary identities, host metadata and A/A data:
`docs/evidence/r174/build-paired.json`. Re-run with:

```
python3 tests/r174/bench_paired.py --baseline /path/to/extracted/R173-kit
```

**Interpretation:** the optimized fixtures use less executable space, while
the unaffected dynamic program has almost the same code size. These timings
are small and noisy; no general build-speed or generated-runtime speedup is
claimed. The 415-byte output reduction on the selected call-heavy fixture is
not representative of all code. Competitor comparisons, cold builds, memory
usage, concurrent builds and the user's Ryzen measurements were not done.

## Provenance, security, and next engineering gates

This release uses the existing first-party GNU `as`/`ld` development-only
origination process to freeze pins and independently reproduce stage
executables. Normal `kru build`/`fast-build` use the pinned native code and
make no host-toolchain calls. `SHA256SUMS` and pins are **unsigned local
integrity checks, not release authentication**.

The next genuine generalized-compiler requirements remain:

1. Versioned wide value IDs and safe register lowering (current **254 vreg**
   and **511 HIR record** bounds remain, except some constant-heavy cases
   are now accepted due to fewer live computations).
2. Independent allocator transfer checker and optimization-remark sideband,
   then bounded multi-block constant propagation/SCCP with actual stable
   def-use information. Avoid optimistic HIR identities before widening.
3. Explicit effect/memory/provenance SSA, aggregate ABI legalization,
   native-source memory/I/O, `bool`, narrow ints, first-class floats, and
   a correctly specified signed/unsigned arithmetic contract.
4. Debug ELF/DWARF and source-map tracking, PI[E] policy and genuine signed
   manifest, then incremental summaries with validated cache invalidation.
5. Measured kernel-specific math/science work, with R167's peer contracts and
   error/footprint/latency boundaries kept separate from compiler timings.

This work is a **tested incremental optimization improvement**, not a claim
that Kru is already competitive with LLVM/Clang, rustc or QBE in general.
