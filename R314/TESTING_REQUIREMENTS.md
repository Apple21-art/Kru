# Required compiler testing standard

Correctness covers the whole changed feature: semantics, negative cases,
boundaries, interactions, state preservation and safe publication. This is a
standing user requirement, also recorded in AGENTS.md for future work.

For each change, document the supported domain and list relevant type/width,
size, CFG, alias/lifetime, effects/traps, allocation/ABI, malformed input,
output and compatibility dimensions. Add independent expectations and varied
programs, not just examples sharing one shape. Compare full-width values and
ordered effects; process exit low bytes alone are insufficient. Verify both
accepted transformations and deliberate refusal to transform unsafe cases.

Use deterministic seeds. Preserve a failing program, raw packet and its
input before reducing it. Never discard a discovered failure to improve a
pass count. Keep targeted regressions after a fix and run inherited suites.
Source, SSA, allocation, emitted execution and publication are separate layers.
Agreement between compiler routes that share code is corroboration, not an
independent semantic oracle.

R298's coverage matrix links contracts to executed tests and explicitly lists
uncovered dimensions. Its schema check validates bookkeeping only; it is not
proof of correctness. The actual regression commands must pass. Assertion
counts include repeated invariants and must not be described as distinct
features. Exhaustive coverage of a finite parameter (such as static rotate
counts) does not exhaust all programs or feature combinations.

Record unsupported/unmeasured work honestly. ABI, ownership, floating-point,
debug, CPU/QEMU and self-hosting requirements outside the experimental scalar
profile keep full v1 and legacy retirement blocked. Competitor claims require
fresh comparable measurements; historical benchmark results retain their
original version labels.
