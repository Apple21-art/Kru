# Current native Kru examples

These examples target the **R139** native scalar compiler. Run all seventeen from the repository root:

```sh
bash examples/showcase/run.sh
```

Or build one directly:

```sh
./kru build examples/showcase/02_recursion.kru /tmp/factorial.elf
/tmp/factorial.elf
```

Every program uses `assert_equal`/`assert` to validate nontrivial calculations, then returns **0**. Failed assertions terminate with status **101**. Successful examples are silent; the runner prints one PASS line after each exit status 0. Assertions validate the full integer value rather than the shell's truncated exit status.

| Example | What it verifies |
| --- | --- |
| [01_mixed_integers.kru](01_mixed_integers.kru) | u32 wrapping, logical shifts, a linear congruential step and checked u32/u64 casts |
| [02_recursion.kru](02_recursion.kru) | Recursive native calls and exact u64 factorials through 20! |
| [03_compile_time_layout.kru](03_compile_time_layout.kru) | Named nested struct/array sizes, alignment, padding and field offsets |
| [04_control_flow.kru](04_control_flow.kru) | Euclid's algorithm, while/loop, break/continue and short-circuit assertions |
| [05_standard_library.kru](05_standard_library.kru) | Bundled source imports: max, gcd, integer square root and bit operations |
| [06_local_library/main.kru](06_local_library/main.kru) | Editable libs/ folder, nested modules, aliases and same-module self calls |
| [07_signed_constants.kru](07_signed_constants.kru) | Signed checked compile-time arithmetic, typed constants and explicit casts |
| [08_function_composition.kru](08_function_composition.kru) | Incoming ABI argument forwarding and division helpers |
| [10_constant_division.kru](10_constant_division.kru) | Full-width division by constant helpers |
| [12_cfg_integer_facts.kru](12_cfg_integer_facts.kru) | Agreeing branch/loop facts, conflicting factors and full-width wraparound |
| [11_integer_library.kru](11_integer_library.kru) | Saturation, Euclidean division and full-u64 integer square root |
| [09_power_of_two_math.kru](09_power_of_two_math.kru) | Exact signed quotients/remainders, unsigned masks and modular shift multiplication |

| [13_bit_operations.kru](13_bit_operations.kru) | Allocation-free bit-operation library interfaces |
| [14_affine_recurrence.kru](14_affine_recurrence.kru) | Exact modular affine-advance helper |
| [15_native_rotates.kru](15_native_rotates.kru) | Exact unsigned rotate primitives and modulo-width counts |
| [16_native_bit_operations.kru](16_native_bit_operations.kru) | Native popcount/CLZ/CTZ/BSWAP, defined zero counts and preserved library count type |

Structs in example 03 are layout declarations only. There are no runtime aggregate instances or field accesses. The `libs/` files in example 06 are imported modules, not standalone entry programs. See [the language guide](../../docs/LANGUAGE.md) for supported syntax and limits.

The runner writes temporary executables under `${TMPDIR:-/tmp}` and removes them on exit. Set `KRU_BIN` to an alternate Kru launcher to compare compiler builds.

[08_function_composition.kru](08_function_composition.kru) demonstrates an incoming process argument passing through forwarding functions, assertions and a division helper. It exercises the R60 ABI forwarding fix.

Example 09 demonstrates the ordinary source expressions accelerated by R61; it does not expose a new operator or intrinsic.

R95 adds `14_affine_recurrence.kru`, verifying an exact allocation-free jump over 2,000,000 modular LCG steps using the first-party `u32` affine-advance helper.

|17_bounded_count_casts|Exact narrowing of bounded bit counts, unchanged library u32 results|

R161 adds `20_library_composition.kru`: all 67 R160 public real and discrete APIs
execute in one 153-function native program. Discrete modules are imported
explicitly because `disc160/mod.kru` provides modular arithmetic.
