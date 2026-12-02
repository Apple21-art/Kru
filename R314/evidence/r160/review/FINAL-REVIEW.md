# Independent R160 mathematical review

Review scope: source real160/disc160 functions, canonical u64 integer sqrt change,
science160 C originator/header and the available native shared object. This
reviewer changed no production source or test-suite file. All new work is under
`evidence/r160/review/`. Review used CPU 1. This report does not certify the whole
compiler, every binary64 input, or any universal performance superiority.

## Findings

1. **Important, resolved and independently retested:** sampled `sinh` and `cosh` exceed the
   current 4e-13 relative test tolerance. Actual compiled Kru `sinh` at input
   bits 13872345861157178553 (-655.132735507933) returns
   -1.657684778431682e284 versus Python math -1.6576847784309864e284.
   `cosh` at bits 13871905311557775998 (-605.0480446923318) returns
   2.9376300397230716e262 versus 2.9376300397217844e262. The largest observed
   tolerance ratios in 100,000 inputs per function were 1.097563 and 1.095452.
   Red evidence is `composed-review-before-compensation.json`. The parent
   added compensated summation to compact exp's reduced-domain series without
   changing tolerance. A fresh 100,000-per-family check passed: sinh/cosh
   maximum tolerance ratios 0.708392 / 0.753575. The exact original reproducers
   now have relative errors 6.66e-15 / 1.44e-14; see
   `hyperbolic-reproducer-fixed.json`.
2. **Previously discovered scalbn defect independently verified fixed.** The
   negative-step 2^-969 scheme reserves enough exponent distance to avoid a
   significant subnormal rounding before the last multiplication. 150,380
   independent exact-bit comparisons against `math.ldexp` passed, including the
   original bits 4379705601621533655 / exponent -1023 reproducer, both signs,
   subnormal boundaries, INT64_MIN/MAX, ±4096 and random full exponent ranges.
3. **Documentation completion pending:** public scalar domains/tolerances must
   distinguish callable internal helpers from end-user algorithms and tested
   accuracy from proofs. `powi` accepts every i64 exponent but the existing
   2e-14 test tolerance covers small exponents; it is not a uniform full-i64
   guarantee. `pow` is restricted, and trig range reduction is bounded.

## New numerical evidence

- `scalar_review.py`: maps actual `kru fast-build` ELF machine functions and
  compares directly to independent Python math. 150,380 scalbn checks and
  100,000 hypot checks passed; half the hypot inputs were tiny subnormal pairs.
- `composed_review.py`: after the fix, 100,000 calls each for compact exp, pow,
  sinh, cosh, tanh, normal_pdf, erf, erfc and log1p all passed their unchanged
  suite tolerances. Red and green evidence are both retained. Power inputs span positive finite
  binary64 and real exponents in [-32,32]. Additional families mix uniform
  bounded samples with wide-exponent raw inputs.
- `native_review.py`: 60 additional LU factor/solve cases covering Hilbert
  matrices, controlled singular-value ranges and scales 1e-250 through 1e250.
  All successful solutions had normalized backward error <=1e-14. Five
  independently chosen bad count/address/full-capacity alias probes rejected
  without changing numerical outputs. See `native-review.json`.
- Sixteen capacity-fixture builds passed, covering eight imports in both
  fast-build and build after the compensated-series change; see
  `capacity-review.json`.
- `nm -D --undefined-only build/r160-native/science160.so` returned no imports.

Commands, from the kit root:

```
python3 evidence/r160/review/scalar_review.py
python3 evidence/r160/review/composed_review.py
python3 evidence/r160/review/native_review.py
nm -D --undefined-only build/r160-native/science160.so
```

## Source and contract audit

All five discrete modules were read. Reduced modular addition/subtraction avoid
word overflow, the multiply loop preserves a reduced accumulator, inverse keeps
unsigned modular coefficients, integer sqrt uses monotone Newton iteration,
and combinatoric routines cancel before multiplication. Fibonacci's final
unused next-state overflow at n=93 does not change its returned value. Factor
helpers have documented trial-division cost. The seven-base primality result is
an established criterion, not a proof contributed by this review.

The full science160 originator and ABI header were read. Checked element counts,
address additions and pairwise spans precede dereferences. Full declared output
and workspace capacities participate in alias checks. Numerical outputs are
committed after error-producing calculations; LU pivots are committed with the
factor. FFT explicitly treats its data as output and uses a separate work span.
No new safety defect was found. Unused matrix entries remain subject to the
stated finiteness contract. Default IEEE MXCSR, finite underflow and valid
mapped caller memory are explicit assumptions.

These are elementary numerical algorithms. Successful solve status does not
assert good conditioning or small forward error. Compensated sums do not
promise to rescue every finite exact result from intermediate overflow.
Twiddle input identity is a caller obligation. Finite-input rejection and
atomic output behavior are separate from algorithmic convergence/accuracy.

## Limitations and inherited evidence

The parent described earlier independent native span/guard-page checks,
100,000 integer sqrt checks and 100,000-per-family sqrt/exp/log/sin checks. They
are not counted as this reviewer's new executions. The main kit test suites
and final packaging/registry/version integration are owned by the parent.
The ABI harness locates the target of a wrapper's first tail jump from actual
compiler output; this is a development-only test technique, not a public ABI.
It tests `fast-build`; the parent separately runs `build` executable checks.
The existing native shared object was exercised; its final reconstruction and
manifest correspondence are integration obligations. No timings were taken.
