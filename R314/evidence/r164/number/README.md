# R164 number-theory evidence

- `contract.json`: PASS, 75413 actual compiled native checks against Python
  integer/SymPy development oracles, five compiled red controls, both native
  compiler flows, original67 and new source API composition, source/compiler
  hashes and resource-shape bounds.
- `comparison-check.json`: PASS, 5512 oracle checks of baseline/candidate and
  development C/GMP peers. **Verification only.** Its one-trial timer observations
  must not be presented as benchmark evidence.
- `comparison.json`: produced by the final serial full benchmark run, when run.
- `checkpoint.json`: stable component file inventory/hashes, current compiler
  identity, verification scope and the remaining root integration action.

Reproduce from the repository root:

```sh
python3 tests/r164/intrinsic_build.py
python3 tests/r164/number_contract.py
python3 tests/r164/number_compare.py --check-only --output evidence/r164/number/comparison-check.json
# Timing must be run serially:
python3 tests/r164/number_compare.py
```

The arithmetic source is first-party Kru; all Python, SymPy, C, GMP, mmap fixture
and binutils use is development-only. The benchmark times native loops calling
actual compiled Kru code, not Python loops. See `docs/math164-number-theory.md`
for contracts, helper preconditions, established algorithm credits, deliberate
factor-search failures and measurement limitations. No formal-proof or universal
performance claim follows from these checks.
