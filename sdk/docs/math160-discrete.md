# Exact mathematics in Kru R160

These are first-party `.kru` functions compiled by Kru's existing native pipeline.
They allocate nothing and use full unsigned 64-bit arithmetic. No GMP, Python,
libc, host compiler or interpreter is part of their execution.

Import a module with `use std::math::disc160::mod as m;`, then call `m::mul(a,b,n)`.
The compact spelling respects the compiler's existing 32-byte qualified-name
limit. R161 composes all five discrete modules together with the real package in
one tested source unit. Import the five discrete modules explicitly: `mod.kru`
is modular arithmetic, not an aggregate index. Global records are now bounded to
65,535 across 256 functions; each function retains local analysis/vreg limits.

| Import suffix | Functions | Contract |
| --- | --- | --- |
| `disc160::mod` | `add`, `sub`, `mul`, `pow`, `inverse` | Exact reduction across all u64 moduli. Modulus0 returns0; inverse returns0 if no inverse exists. |
| `disc160::int` | `gcd`, `lcm`, `ceil_div`, `floor_log2`, `isqrt`, `is_square` | Exact. lcm overflow and division by0 return0; floor_log2(0)=64 sentinel. |
| `disc160::comb` | `factorial`, `fibonacci`, `binomial`, `permute`, `catalan` | Exact representable result, otherwise0. factorial through20, Fibonacci through93, Catalan through36. |
| `disc160::prime` | `is_prime` | Deterministic Miller–Rabin over every u64, with the established seven bases; variable time. `witness` is an implementation helper, not counted as a separate end-user algorithm. |
| `disc160::factor` | `count`, `totient`, `mobius`, R164 `bounded` | Exact divisor functions retain trial-division fallback, with an exact prime-input shortcut. `bounded` separately returns a certified prime divisor or explicit failure. count(0)=totient(0)=0. mobius encodes mu+1 as0/1/2, with0 also used for n=0. |
| `u64::isqrt` | existing `isqrt` | Standard API now uses the same monotone integer Newton method. |

The inverse's zero sentinel cannot be confused with a valid inverse when m>=2.
Other zero sentinels deliberately trade a compact scalar API for a separate
status/result type; callers requiring distinct overflow and legitimate zero must
validate the documented domain. A future typed-result layer should remove this
ambiguity, without silently changing these private-build contracts.

In R164, modular multiplication retains a native-word product/remainder fast
path. Overflowing products use exact high-half multiplication and normalized
radix-2^32 reduction. Large odd-modulus exponentiation uses Montgomery arithmetic;
other cases retain binary exponentiation. The inverse uses Euclid while keeping
modular coefficients unsigned. Primality's witnesses are 2,325,9375,28178,450775,
9780504,1795265022; this is an established witness set, not a Kru invention.
See [R164 number theory](math164-number-theory.md) for the full contracts,
arithmetic invariants, bounded-factor sentinels, credits and reproduction.

GCD uses binary shifts/subtraction with defined trailing-zero primitives. Integer
sqrt seeds at `2^ceil(bit_length(n)/2)` and decreases until Newton stops decreasing.
For n>=2, the seed is above the true root; division avoids squared overflow.
The largest initial sum x+n/x fits well below u64 overflow. Exact results were
compared against Python integers at edges, powers of two, and randomized u64s.

Binomial cancels numerator/denominator and accumulated factors before multiplying,
so it accepts representable results whose naive intermediate factorials overflow.
Catalan cancels each recurrence denominator; Catalan36 fits despite its central
binomial coefficient not fitting. The old exact divisor functions
retain O(sqrt(n)) composite worst-case trial division and are intended for
small/moderate composites. R164 handles prime inputs with deterministic u64
primality and supplies a separate bounded prime-divisor search; its explicit
search-failure sentinel never changes the old exact contracts.

Reproduce: `python3 -m unittest tests.r160.test_discrete -v`.
Performance evidence: `benchmarks/r160/isqrt/compare.py`; it uses real compiled
Kru machine code and retains every workload plus an A/A repeat. The C file used
there only times native calls and is a development dependency.

Witness-set reference: [SymPy primality implementation](https://github.com/sympy/sympy/blob/master/sympy/ntheory/primetest.py) records the established seven-base test below2^64. The Kru code is independently implemented,not a SymPy runtime binding.
