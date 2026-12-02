# R164 complex arithmetic

`stdlib/math/cx164.kru` provides 17 public operations, implemented entirely in
Kru source. Its five implementation helpers are `prod`, `exponent`, `unit`,
`pick`, and `dot`. It imports the existing source `real160::scaling` and
`real160::roots` modules. Neither the module nor those dependencies call a C,
Python, libc, or libm numerical kernel. The assembly and C files in
`tests/r164/complex*` are development observers and comparison fixtures only.

## Values and public API

Import `use std::math::cx164 as c;`. `Complex164 {re:u64,im:u64}` stores two
IEEE binary64 **bit encodings**, rather than numeric integer components. The
existing small-struct ABI passes the two fields in general-purpose registers
and returns the fields in `rax` / `rdx`. Ordinary `z.re` and `z.im` source field
accesses work through both the direct and aliased module import.

| Function | Arguments | Result |
|---|---|---|
| `new` | `re:u64, im:u64` | Pair containing the supplied bit patterns |
| `from_real` | `re:u64` | Pair containing `re` and positive zero |
| `nan` | none | Canonical quiet-NaN pair |
| `is_finite` | pair | 1 if both fields are finite, otherwise 0 |
| `is_zero` | pair | 1 if both fields are signed zeros, otherwise 0 |
| `neg` | pair | Both sign bits flipped |
| `conj` | pair | Imaginary sign bit flipped |
| `add`, `sub` | two pairs | Componentwise sum or difference |
| `scale` | pair, scalar `u64` binary64 encoding | Componentwise product |
| `mul`, `div` | two pairs | Complex product or quotient |
| `square` | pair | `mul(z,z)` |
| `reciprocal` | pair | `div(1+0i,z)` |
| `norm`, `abs` | pair | Binary64 encoding of the Euclidean magnitude |
| `abs2` | pair | Binary64 encoding of the squared magnitude |

`new`, `from_real`, `neg`, and `conj` preserve the supplied bit payloads except
for their explicitly stated imaginary-zero/sign-bit transformation. They do
not quiet signaling NaNs. The predicates are integer bit tests.

## Arithmetic contract

The arithmetic profile requires finite input components, a finite real scale,
round-to-nearest/ties-to-even, and gradual underflow (FTZ/DAZ disabled). Any
nonfinite arithmetic input returns `{0x7ff8000000000000,
0x7ff8000000000000}`. Scalar magnitude functions return
`0x7ff8000000000000` for a nonfinite input pair. A divisor with two signed-zero
components, including every combination of positive and negative zeros,
returns the canonical quiet-NaN pair. This is an explicit finite-input
profile; it does not implement the extended C99 complex-infinity conventions.

Finite operations can return infinity when a component overflows, and can
return subnormals or signed zeros when a component underflows. The scaled
implementation retains a finite or cancelling component when a companion
component overflows. It avoids the familiar avoidable `x*x` overflow,
`x*x` underflow, and `inf/inf` failure in naive norm and division formulas.
Correct rounding, a universal componentwise ULP bound, and exact
classification at every overflow rounding boundary are not promised.

The componentwise primitive operations `add`, `sub`, and `scale` retain the
ordinary IEEE signed-zero behavior. The compensated dot used by `mul`, `div`,
`square`, `reciprocal`, and `abs2` canonicalizes an **exact zero** to positive
zero. A negative nonzero result rounded to zero can retain negative zero.
`norm`, `abs`, and `abs2` return positive zero for either signed-zero pair.
Floating-point exception flags can be raised by the scalar primitives.

## Scaling and cancellation

For nonzero finite input `x`, `exponent(x)` is its integer binary exponent.
`unit(x,e)` removes that exponent with integer bit operations. Normal inputs
keep sign and fraction while replacing the exponent field with 1023. For a
subnormal, shifting its fraction left by `-1022-e` puts the leading one at
bit 52, with every lower bit preserved; removing that leading bit and inserting
exponent 1023 produces the exact normalized value. Signed zeros pass through.
Thus `x = unit(x,e) * 2^e` exactly, including every subnormal leading-bit
position. Four calls to floating-point `scalbn` per dot are avoided.

`prod` uses Dekker splitting with splitter `2^27+1` on normalized operands.
Its two components represent a rounded product and its residual. `dot`
retains integer product exponents, aligns the high and residual parts, and
uses a compensated sum before the final result scaling. Separate operand
normalization matters: one common scale for all four inputs could discard a
tiny operand whose product with a huge other operand is significant.

Multiplication uses two such dots. Division uses two numerator dots and a
positive denominator dot, divides their normalized values, and combines their
integer exponents. Norm delegates to the existing scaled `hypot`; its Newton
square root is an approximation, not a correctly-rounded square root claim.

## Executed numerical evidence

`accuracy.json` records 4,758 deterministic input pairs and 47,566 native
arithmetic/magnitude invocations. The corpus includes signed components,
minimum subnormal and normal values, maximum finite values, `1e-300` through
`1e300`, mixed-scale components, all 52 subnormal leading positions, adjacent
binary64 values, exact and near product cancellation, self division, and
seeded random exponents over the entire binary64 finite range.

Arithmetic references use exact Python `Fraction` values of the input binary64
numbers; each component is rounded independently for the ULP comparison.
Magnitude references use mpmath at 180 decimal digits. Python complex objects
only carry input component pairs. The measured kernels are compiled by the
release `kru fast-build` command, mapped from their generated native images,
and invoked through the pair-register ABI by the math-free assembly bridge.
Compilation and Python oracle work are not part of any kernel timing.

| Operation | Cases | Largest observed component ULP distance | Largest observed error units |
|---|---:|---:|---:|
| add | 4,758 | 0 | 0.707107 |
| sub | 4,758 | 0 | 0.707107 |
| scale | 4,758 | 0 | 0.489756 |
| mul | 4,758 | 1 | 0.500000 |
| div | 4,752 | 2 | 1.072946 |
| square | 4,758 | 0 | 0.475009 |
| reciprocal | 4,750 | 1 | 0.975112 |
| norm | 4,758 | 2 | 0.976826 |
| abs | 4,758 | 2 | 0.976826 |
| abs2 | 4,758 | 0 | 0.472623 |

Error units use the exact-result maximum component magnitude:
`unit = max(2^-1074, 2^-52 * max(abs(real),abs(imag)))`. The reported error is
the Euclidean error of finite output components divided by this unit (a scalar
error for magnitude functions). Overflowed components have a separate
classification check. Component ULP distances are also recorded separately.
This normwise measure remains useful around a small cancelling component;
the corpus maxima are empirical regressions, not a theorem or a uniform ULP
guarantee for all ill-conditioned inputs. The recorded corpus has zero
nonfinite/range-classification mismatches. Zero divisors are omitted from the
accuracy calculation and are checked explicitly by the contract test.

`contract.json` records 2,488 checks: 1,173 payload, sign, zero-divisor,
nonfinite-domain, and per-component overflow checks; 1,312 direct exact
normalization equivalence checks; and three native benchmark-entry checks. `complex_composition.kru` composes all 17 public
operations in one imported source with field-level assertions; its small
helper functions respect the compiler's current per-function virtual-register
capacity. `complex_smoke.kru` independently checks `norm(3+4i)=5` and self
division. Both compile and execute successfully.

`red.json` records three actual compiled naive failures (overflowing norm,
underflowing squared norm, and overflowing self division), and rejection of
the new module by the preserved R163 baseline. `compiler-phi-repro.kru`
preserves the original nested-loop/conditional PHI reproducer encountered
while composing the source module. It now compiles and executes with the frozen R164 CLI and is retained as
compiler regression input. The current source uses a small `pick` helper for
its exponent choice.

## Reproduction and optional timing

From the release root:

```sh
./kru fast-build tests/r164/complex_composition.kru /tmp/complex164.elf
/tmp/complex164.elf
python tests/r164/complex_red.py
python tests/r164/complex_contract.py
python tests/r164/complex_accuracy.py
python tests/r164/complex_bench.py --iterations 10000 --repeats 7
```

The development Python environment must provide mpmath; the accuracy harness
also recognizes the existing workspace `dev-python160` dependency directory.
The contract and benchmark observers require a development C compiler to
assemble their bridge. Production Kru programs require neither dependency.

The optional benchmark compares identical function-pointer/assembly loops
for generated Kru and C11 complex multiplication/division or libm `hypot`
(two-register pair returns for complex values; scalar `rax` returns for norm),
with `-O3 -march=native -fno-fast-math -ffp-contract=off`. It reports individual
samples and medians, rotates pair order, and excludes compilation. It uses
ordinary finite inputs: it is a scalar-call measurement, not a complete
application or equal-accuracy theorem. No timing result is implied merely by
providing this fixture; use the generated benchmark JSON when measurements
have actually been run serially.


Final serial measurements are now in `benchmark.json` (one million calls per
sample, seven paired rotations); the initial short run remains in
`benchmark-pilot.json`. On this host these robust scalar source kernels are
substantially slower than the native C11/libm observer on its ordinary finite
inputs. See the engineering report for all ratios and the differing numerical
contracts; accuracy coverage is not evidence of a throughput win.
