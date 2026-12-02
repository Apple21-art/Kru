# Kru R285 — Native SSA liveness and RHS operand caching

**Status:** experimental opt-in native Machine-SSA tool, with the installed R284 compiler and its seven versioned executables **byte-for-byte unchanged**. This is not a production compiler upgrade, a completed general register allocator, or full source-to-Machine lowering.

## Implemented

The `tools/experimental/r285/kru-ssa-machine-r285` native x86-64 assembly tool extends the bounded `KCFG284!` packet emitter:

1. Precomputes local last-use indices in O(operations) per predecessor basic block, with no dynamic allocation (256 scalar operations per predecessor maximum).
2. Pins predecessor-specific PHI sources and successor-observed values to their stable typed spill slots; conservatively stores results when subsequent uses cannot be satisfied directly.
3. Reuses an immediately preceding LHS definition in RAX or XMM0 and omits safe dead/intermediate stores.
4. Tracks the *verified* RHS SSA identity held in RCX and XMM1 independently; repeated RHS uses avoid redundant stack reloads. Each predecessor block resets both caches. Integer/f64 `MOV` selects its type, avoiding a cross-register-class error.
5. Preserves the R284 packet verifier, executable PHI edge blocks, branch relocation contract and non-executable stack.

**Implementation scope:** an opt-in bounded two-predecessor Machine CFG. It still uses spill-backed SSA storage, not full lifetime-aware register allocation. No complete Kru source function is lowered by this new tool.

## Executed verification

| Suite | Result |
|---|---:|
| R284 inherited Machine-SSA tests against R285 executable | 2,256 assertions passed |
| R285 last-use differential execution suite | 1,232 assertions passed |
| New RHS-cache, branch reset, integer/FP, fuzz and differential suite | 2,116 assertions passed |
| Total directly exercised assertions across suites | **5,604** |

The tests compile actual generated ELF files, execute both branch choices, compare the exact eight-byte result with the unchanged R284 tool and independently verify selected arithmetic cases. Invalid inputs must not publish partial output. Python is used only for offline testing, not the compiler runtime.

## Generated code size (tested fixtures)

| Workload | R284 generated ELF | R285 experimental ELF | Reduction |
|---|---:|---:|---:|
| 256-op additive integer SSA chain | 17,065 B | 9,939 B | 41.8% |
| 256-op integer chain with changing RHS (op 2) | 17,073 B | 10,493 B | 38.5% |
| 256-op f64 chain with changing RHS (op 8) | 18,619 B | 11,087 B | 40.5% |

These are file sizes in selected test programs. **No claim about end-to-end Kru compilation throughput or generated execution-speed gains** is made. Stack-frame size is unchanged because SSA value locations are not yet coalesced.

## Reproduce from the extracted kit

```sh
sh tools/experimental/r285/rebuild.sh
python3 tests/r284/test_native_ssa_machine.py tools/experimental/r285/kru-ssa-machine-r285
python3 tools/experimental/r285/test_liveness.py
python3 tools/experimental/r285/test_rhs_cache.py
python3 tools/development/verify_tree.py
```

## Production compatibility and readiness gate

Installed R284 backend SHA-256: `a1c15fc2d3be6e4f6756c40a0f053046e5c22b12c44e1586fd8bbf9a18845aa0`. The seven native release executables are byte-for-byte identical to the supplied R284 package. R284's historical suite was previously reported as passing; it was **not rerun in full** for this opt-in-only extension.

Next architecture work: source-SSA instruction export and arbitrary multi-block CFG lowering; lifetime/interference-based physical allocation and spills around calls; full aggregate/calling-convention support; DWARF; self-hosting; CPU multiversioning and cross-generation execution. The retirement gate remains blocked.
