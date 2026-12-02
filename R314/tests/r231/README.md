# R231 native multi-loop release tests

`native_multi_loop.py` checks that a single function with three independent
for-loops emits the SSE2 fill, copy and sum paths, not a scalar path merely
because there are multiple backedges. It checks all trip counts around the
vector threshold, exact/overrun bounds, public-driver pinning, typed Machine
replay and two separate scalar loops being unrolled. A mixed scalar loop
between two vector candidates must not invalidate the vector candidates.
Nested loops and more than 16 backedges preserve scalar equivalence.

`differential_fuzz.py` generates 72 deterministic valid source programs with
one through nine ordered, side-effecting loops and executes each on 12 varied
inputs. Every optimized executable is compared against the explicit
`--scalar-loops` backend. This is a semantic regression test, not a formal
proof or an arbitrary-program fuzzer.

```sh
python3 tests/r231/native_multi_loop.py
python3 tests/r231/differential_fuzz.py
sh tools/development/rebuild_r231_native.sh
```

The compiler itself is freestanding x86-64 assembly. Python is used only for
offline testing, generation of test programs and benchmarking.
