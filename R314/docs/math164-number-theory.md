# Exact u64 number theory in R164

R164 accelerates the existing first-party modular arithmetic and adds one bounded
prime-divisor search. The implementation is ordinary `.kru` compiled by Kru's
native pipeline. It has no host numerical-library, C, Python, VM or heap runtime
dependency. Python, SymPy, GCC and GMP below are development checks and peers.
All arithmetic is variable time; these APIs make no cryptographic timing claim.

```kru
use std::math::disc160::mod as m;
use std::math::disc160::factor as f;
// Full u64 modulus and operands, with an exact u64 result.
let x := m::mul(18446744073709551614u64,18446744073709551614u64,18446744073709551615u64)
// Explicit seed and polynomial-evaluation budget; zero is a search failure.
let d := f::bounded(1000036000099u64,17u64,250000u64)
```

The complete executable example is [number_smoke.kru](../tests/r164/number_smoke.kru).

| Public API | Contract |
| --- | --- |
| `disc160::mod::{add,sub,mul}` | Exact `(a+b) mod m`, `(a-b) mod m`, `(a*b) mod m`; modulus zero returns zero. |
| `disc160::mod::pow(a,e,m)` | Exact modular exponentiation for every u64 exponent. Moduli zero/one return zero, including exponent zero. For `m>1`, exponent zero returns one. |
| `disc160::mod::inverse(a,m)` | Exact inverse for `m>=2` and `gcd(a,m)=1`; otherwise zero. |
| `disc160::prime::is_prime(n)` | Deterministic Miller–Rabin throughout u64 with the established seven bases. |
| `disc160::factor::{count,totient,mobius}` | Existing exact contracts retained, including trial-division fallback for composites. Zero inputs return zero; `mobius` encodes `mu+1`. Prime inputs now use the exact primality shortcut. Composite worst-case work remains proportional to `sqrt(n)`. |
| `disc160::factor::bounded(n,seed,budget)` | Returns a certified prime divisor, or an explicit sentinel below. One deterministic trajectory for the supplied seed; no implicit retries or unbounded fallback. |

| `bounded` result | Meaning |
| --- | --- |
| `1` | Invalid input `n<2`. |
| `0` | Budget exhausted, degenerate cycle/batch, or a discovered split did not yield a prime divisor certified by this run. This never means prime. |
| `d>=2` | `d` divides `n` and deterministic u64 primality certifies `d`. Prime input returns `n`. Factors two and three and primality checks can return before any rho evaluation, even with budget zero. |

`budget` counts the rho polynomial evaluations `x -> x*x+c mod n`. Each evaluation
checks and decrements the remaining budget. Modular arithmetic, batched GCDs,
initialization, and fixed bounded u64 primality work are additional costs. A batch
contains at most 32 differences. A GCD equal to the input reports failure directly;
this compact variant has no recovery replay. The implementation also returns zero
when both sides of a composite split are composite. For example, `5^27` with seed
17 and budget 250000 produces a raw rho divisor 625, which the public function
rejects as composite. Callers may select another seed explicitly.

The retained cases include degenerate failures for 35 and 49 at seeds 1, 17, and
164, and successful searches for the near-u64 semiprime
`4294967291*4294967279 = 18446743979220271189` at those same seeds with budget
250000. These examples establish observed behavior, not universal success rates.

## Arithmetic construction

`mul_hi_u64(a,b)` is the exact high half of the unsigned 128-bit product. Modular
multiplication first reduces both operands. When their high product word is zero,
it keeps the native product/remainder path. Otherwise it reduces the two-word
product using normalized radix-`2^32` long division, the established Knuth
Algorithm D / Hacker's Delight `divlu` construction. It does not spend 64
iterations doubling and adding as the R163 overflow fallback did.

For reduced `x,y<m`, `x*y<m*2^64`, so the high product word is below `m`. This
satisfies the reducer's one-word quotient precondition. Normalization supplies a
high divisor digit at least `2^31`. The quotient-digit correction checks the radix
bound before multiplying the candidate digit, and exits when the remainder
estimate reaches the radix. This avoids overflow in the correction comparison.
The zero normalization shift is handled separately, avoiding a shift by 64.

Large odd moduli (`m>2^32`) and exponents above three use single-word Montgomery
exponentiation with radix `R=2^64`. Setup occurs within each public call. Even
moduli, small moduli and short exponents retain binary exponentiation with exact
modular multiplication. Modulus zero/one and exponent zero return before setup.

Montgomery multiplication uses `q = low(a*b)*(-m^-1) mod R`. The low word of
`a*b+q*m` cancels, but this sum can require 129 bits. The implementation preserves
both overflow of the two high words and carry from low-word cancellation. For
reduced inputs the divided sum is below `2m`; one final subtraction, including
the recorded carry, gives the canonical result. Six Newton doublings compute the
inverse modulo `R` for odd `m`.

The `nt164` functions are internal helpers with explicit preconditions, not extra
unrestricted numerical APIs:

| Helper | Preconditions |
| --- | --- |
| `reduce::q32(u,digit,v)` | `v>=2^63`, `u<v`, `digit<2^32`. Returns one quotient digit. |
| `reduce::normalized(hi,lo,v,s)` | `v!=0`, `hi<v`, `s=clz64(v)`. Returns the two-word remainder. |
| `reduce::wide(hi,lo,v)` | General u128-by-u64 remainder; `v=0` returns zero. |
| `mont::{nprime,pow}` | Odd modulus greater than one. |
| `mont::mul(a,b,m,np)` | Additionally `a<m`, `b<m`, `np=nprime(m)`. |
| `rho::brent(n,seed,budget)` | Odd composite `n>=5`. Returns a proper divisor or zero; its divisor may itself be composite. |

No new algorithm is claimed. Credits: Donald Knuth, *The Art of Computer
Programming*, Volume 2, Algorithm D, §4.3.1; Henry S. Warren Jr., *Hacker's Delight*,
[division chapters](https://www.informit.com/store/hackers-delight-9780133085037);
Peter L. Montgomery, [Modular Multiplication Without Trial Division (1985)](https://doi.org/10.1090/S0025-5718-1985-0777282-X);
and Richard P. Brent, [An Improved Monte Carlo Factorization Algorithm (1980)](https://maths-people.anu.edu.au/~brent/pub/pub051.html).
The seven Miller–Rabin bases remain 2, 325, 9375, 28178, 450775, 9780504 and
1795265022; the existing [SymPy source reference](https://github.com/sympy/sympy/blob/master/sympy/ntheory/primetest.py)
records this established u64 witness set.

## Reproduction and limits of the evidence

```sh
python3 tests/r164/intrinsic_build.py
python3 tests/r164/number_contract.py
python3 tests/r164/number_compare.py --check-only --output evidence/r164/number/comparison-check.json
# Run timing serially on an idle host:
python3 tests/r164/number_compare.py
```

`KRU_NUMBER164_COMPILER` can select a prepared fused compiler;
`KRU_NUMBER164_STAGE_DIR` selects the corresponding standalone stage directory.
The contract report records the compiler and source hashes. The development
fixture copies compiled code into anonymous RW memory, then seals it RX before
calling it. This fixture behavior makes no claim about the production loader.

The contract run retained in `evidence/r164/number/contract.json` executes 75,413
checks against Python integer and SymPy oracles. Coverage includes every
normalization shift 0–63; zero/max/near-u64 limits; squares and powers; odd/even
moduli; zero and maximal exponents; invertible and noninvertible inputs;
pseudoprimes; bounded-factor success and explicit failure; and unchanged divisor
function results. Five independently compiled mutants fail the oracle: quotient
digit correction, cross-word normalization, high-sum carry, low-cancellation
carry, and bypassing the prime-divisor certificate.

The original 67 real/discrete API program and the new source example execute in
both fused and standalone native flows, with identical emitted ELF bytes. The
original composition contains 161 functions and 6347 HIR records; its largest
function has 188 records and 153 declared vreg slots. The new example contains
25 functions and 1333 HIR records; its largest function has 156 records and 131
vreg slots. These fit the existing per-function 511-record/254-vreg and 32-byte
function-name bounds. Number helper declarations also stay within the existing
16 named-local/parameter source slots. This is regression evidence, not an
exhaustive proof over u64 inputs.

The comparison harness compiles the old R163 and new modular sources with the
same R164 compiler. It times direct native calls in C loops, retaining every
prespecified workload, randomized order, an A/A repeat, raw observations,
checksums, artifact sizes/hashes and host/tool versions. Python input generation,
validation, compilation, mapping and process startup are outside the timer.
Kru modular/Montgomery setup remains inside each call. The exact C `__uint128_t`
peer and GMP `mpn_mul_1` plus `mpn_mod_1` use the same u64 values and semantics;
GMP limb scratch exists before timing. GMP powering uses preconverted,
preallocated `mpz` input/output objects, with internal working allocations and
result extraction timed. This disclosed API advantage must accompany any GMP
power comparison. The GMP low-level calling contracts are documented in its
[official manual](https://gmplib.org/manual/Low_002dlevel-Functions).

`comparison-check.json` is verification-only evidence (5512 oracle checks), not
a performance result. A full run writes `comparison.json`. Medians on one host do
not establish a universal compiler/library victory, energy/resource superiority,
constant-time behavior, or a formal correctness result. Keep small-input losses
and GMP/native-peer losses when reporting the measured results.
