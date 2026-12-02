# Pure Kru binary64 mathematics

56 end-user scalar operations written in `.kru`.
Import only the needed module, for example:

```kru
use std::math::real160::roots as roots;
pub fn main()->i32 {
    let five := roots::hypot(4613937818241073152u64,4616189618054758400u64)
    assert_equal(five,4617315517961601024u64)
    ret 0
}
```

Those integers encode binary64 3.0,4.0 and5.0. They are **bits**, not numeric
integer-to-float casts. Existing `f64_add_bits`, `f64_sub_bits`, `f64_mul_bits`
and `f64_div_bits` execute native SSE2 arithmetic. This library uses them through
Kru's ordinary compiler; it has no C, Python, libm or external numerical runtime.
First-class f64 syntax, arrays and a source-safe wrapper for native science are
still future work. NaN results are checked by quiet-NaN class, not one payload.

## Public API

All real inputs/results use u64 bit carriers except where explicitly stated.
Use `std::math::real160::<module>`; qualified implementation names are
`math::real160::<module>::<operation>`.

| Module | Operations | Domain and behavior |
| --- | --- | --- |
| bits | abs,neg,copysign,is_nan,is_inf,is_finite,is_zero,signbit,ordered_key,minimum,maximum | Bit classification/sign operations cover all encodings. Predicates return integer0/1. ordered_key is an ordering transform, not a numeric conversion or standardized NaN totalOrder. min/max propagate a quiet NaN; zero ties choose -0/+0 respectively. |
| next | next_up,next_down,next_after | Adjacent binary64 values; signed zero/infinity/subnormal boundaries handled, NaNs quieted. |
| round | trunc,floor,ceil,round_even,round_away | Integral binary64 results; exact ties-to-even or ties-away as named, preserve negative zero. Nonfinite values pass through/quiet. |
| scaling | scalbn,ilogb | scalbn(x,n:i64) scales by2^n, handling overflow/underflow and signed zeros. ilogb returns i64; zero sentinel -2147483648, nonfinite sentinel2147483647. |
| cvt | from_small,to_small | from_small accepts integer i64 in[-2^53,2^53], returns exact encoding; outside ->qNaN. to_small truncates finite real abs(x)<=2^53 to i64; invalid ->INT64_MIN. |
| roots | sqrt,hypot,cbrt | sqrt negative nonzero ->qNaN, -0 preserved. Scaled hypot avoids unnecessary squaring overflow and gives infinity priority over NaN. cbrt accepts signed inputs and preserves signed zeros and infinities. |
| exp | exp,expm1 | Natural exponential, overflow ->+infinity, underflow ->+0/subnormal; expm1 preserves tiny arguments and signed zero. |
| log | log,log1p,log2,log10 | Natural/base2/base10 logs: zero ->-infinity, negative ->qNaN. log1p(-1)=-infinity; x<-1 ->qNaN; small arguments avoid subtractive loss. |
| ipow | powi | Binary64 base and i64 exponent; exponentiation by squaring, exponent0 ->1, including NaN^0. Full i64 control range accepted. Error can grow with exponent: no small uniform relative-error promise for huge abs(n). |
| power | pow,pow_full | `pow` retains the bounded nonnegative-base API with finite exponent magnitude ≤ 32. `pow_full` accepts all binary64 classes, with signed bases for integer exponents and IEEE-style identities, signed zero, overflow and underflow. |
| trig | sin,cos,tan,atan,atan2,asin,acos | Forward trig accepts all finite binary64 radians. It uses the three-part pi/2 split through 1,000,000 and a 1,216-bit fixed-point reduction above that. Inverse trig returns radians. `atan2(y,x)` covers all quadrants and signed axes. `asin` and `acos` accept magnitude ≤ 1. |
| hyperbolic | sinh,cosh,tanh,asinh,acosh,atanh | `asinh` accepts all finite real arguments. `acosh` accepts x ≥ 1. `atanh` accepts magnitude ≤ 1, with signed infinity at ±1. sinh and cosh apply the factor of one-half during exponential scaling. |
| spec | erf,erfc,normal_cdf,normal_pdf | `erf` and `erfc` use piecewise rational approximations. `erfc` splits its exponent and preserves subnormal tails. CDF applies `erfc` after multiplication by −1/√2. PDF evaluates exp(−x²/2)/√(2π). |
| mix | clamp,lerp,smoothstep,inverse_lerp | clamp NaNs or reversed ordered bounds ->qNaN. lerp requires finite endpoints,0<=t<=1; uses sign-aware interpolation. smoothstep clamps to[0,1]. inverse_lerp requires finite inputs and unequal endpoints; rescales overflowing differences. |

`compact`, `reduce`, `exp::{reduced,series}`, `log::series`, `power::ln`,
`trig::{kernel,sin_poly,cos_poly}`, `hyperbolic::mix`,
`spec::tail` and `mix::{nan,finite,key}` are helpers with narrower preconditions,
not additional end-user algorithms. R161 supports importing the entire real160
directory and composing all 47 public real operations with all 20 public discrete
operations. See `examples/showcase/20_library_composition.kru` and
`evidence/r161/source-candidate.json`. The compiler now permits 256 functions and
65,535 global records, while each function remains limited to 511 HIR and 511
lowered Machine records, with separate local vreg bounds and 32-byte names.

The R168 preview accuracy suite samples quadrant boundaries, neighbors of
multiples of pi/2, both sides of the hyperbolic overflow threshold, and
signed zeros and subnormals. It compares actual compiled functions with a
110-decimal-digit oracle. See `tests/r168/real_accuracy.py` for the corpus.

## Numerical profile and evidence

Require the ordinary IEEE round-to-nearest-even environment, gradual underflow
(FTZ/DAZ off), and masked FP exceptions. Controls are a caller responsibility;
these source functions do not install a floating-point environment. Sticky FP
flags may change. Operation order is explicit; no fast-math or FMA is assumed.

The following are **test acceptance tolerances**, not formal uniform error bounds
or correct-rounding guarantees. Relative/absolute errors are evaluated against
independently computed Python math results on deterministic edges/random cases.

| Functions | Relative tolerance | Absolute allowance / tested limitation |
| --- | ---: | --- |
| sqrt / hypot | 4e-16 /8e-16 | Random encodings, normal/subnormal/extreme inputs. |
| exp,expm1 | 3e-13 | One minimum subnormal; exponent range through underflow/overflow boundary. |
| log,log2,log10 | 3e-15 | Additional2e-15 absolute allowance. |
| log1p | 3e-15 | One minimum subnormal. |
| powi | 2e-14 | Sampled integer exponents mostly[-30,30], plus40; not a full-i64 error bound. |
| pow | 4e-12 | One minimum subnormal; sampled positive bases/exponents within its domain. |
| sin,cos | 0 | Historical absolute tolerance 3e-14 through 1e6. R169 full-range sample maximum 2 ULP. |
| tan | 3e-10 | Absolute3e-10, with abs(cos(x))>=1e-6. |
| sinh,cosh,tanh | 4e-13 | One minimum subnormal. Large positive/negative arguments included. |
| erf,erfc | — | R169 sample maxima of 1 and 2 ULP, including the subnormal erfc tail. |
| normal_cdf | 0 | Historical absolute tolerance 2e-7. |
| normal_pdf | 5e-13 | One minimum subnormal. |

The retained complete integration run covers3,890 cases through3,302 actual
fast-build/build invocations before the compact-exp compensation repair. The
post-repair suite and independent review separately rerun dependent functions.
Exact regressions preserve the subnormal scalbn double-rounding failure and
large sinh/cosh failures before their corrections. Review additionally tests
150,380 exact scalbn results and100,000 actual calls per selected numerical
family; consult evidence/r160/review for the bounded coverage and observed maxima.

Reproduce the full deterministic oracle:
`python3 tests/r160/test_real.py --cases 48 --modes fast-build build`.
Focused runtime accuracy regression:
`python3 -m unittest tests.r160.test_compact_accuracy -v`.
