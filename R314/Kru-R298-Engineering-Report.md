# Kru R298 — feature-wide correctness and native positive strides

R298 extends the actual assembly SSA compiler to summarize positive constant
signed-i32 induction strides, with a proof that the final increment cannot
overflow. It also adds an independent loop-plan verifier and a substantially
broader correctness gate. The user's requirement to test the whole changed
feature is now recorded in `AGENTS.md`, `TESTING_REQUIREMENTS.md` and the
versioned coverage matrix for future work.

**Full-language v1, legacy retirement and universal competitor superiority
remain BLOCKED.** The implemented scope is still one zero-argument integer
function, i32/u32/i64/u64 accumulators, at most 1,024 records, 256 source vregs
and 256 blocks. This release does not claim arbitrary CFG-loop optimization,
full ABI/ownership/FP/debug parity, native self-hosting or cross-CPU coverage.

## Native implementation

For signed entry L, bound H and constant positive i32 stride K, the compiler
computes `N = max(ceil((H-L)/K), 0)` in 64-bit arithmetic. It requires
`F = L + N*K <= INT32_MAX` before replacing the loop. Monotonicity then proves
all increments remain in range. The division numerator is below 2^33 and
all intermediate arithmetic fits 64 bits. A non-divisible interval may finish
above H; the actual F, rather than H, is preserved in the induction PHI.

Zero-trip loops preserve the entry state. Zero, negative, unknown, or possibly
wrapping strides retain their original loop code. Either operand order of the
counter ADD is supported. Affine, bitwise and logical-rotate accumulator
families keep their existing modular semantics, effect/trap checks and escape
restrictions. No new persistent register or BSS analysis table is introduced.

The proof is implemented in `compiler/machine/wide298_loop_stride.S`, called
from the real R297 native analyzer. Ordinary `build` and full-language native
fallback semantics remain compatible. CLI version/help identify R298 and the
bounded scalar route. Production compilation invokes no Python, C runtime,
GCC, Clang, LLVM, shell, assembler or linker; these remain development and
reference tools. The host verifier is an optional independent audit tool.

## Independent transformation verification

`tools/verification/verify_loop_summaries298.py` reads canonical SSA,
allocation and loop audit packets. The existing packet versions remain
`KSSA294!`, `KREG295!` v2 and `KLOP297!` v1. The loop packet's final counter
may now exceed the bound while remaining signed-i32 safe.

The checker validates bounded lengths, typed opcode domains, PHI/outgoing
provenance, terminator/directory agreement, reachability/dominance, alias
constraints, physical liveness/interference, spill slots, constant values,
loop shape, positive stride, overflow exclusion, effects, shifts and escapes.
It derives affine results with modular 2x2 matrix powers. Bitwise and rotate
results use per-bit input-index/flip functions and function composition,
independently of the native mask/parity/rotation implementation. An explicit
worklist handles deep expressions at the full record limit.

This validates reported summary proposals against the supplied graph and
allocation. It does not prove source parsing, arbitrary ELF bytes, inventory
completeness or the entire compiler. Separate execution tests validate actual
machine-code behavior. No audit packet is accepted as native codegen input.

## Varied semantic and adversarial evidence

| Check | Executed coverage |
| --- | --- |
| Generated full-state programs | 1,080 typed IR programs; 17,040 executable runs |
| Exact observable bytes compared | 387,536, including every accumulator/counter bit, final predicate and ordered effects |
| Independently checked summaries | 1,052 in the new generated corpus; inherited R297 cases also pass the checker |
| CFG variation | 568 backward-exit layouts, nested/conditional source loops, comparison forms and both increment operand orders |
| Large induction | 36 huge-trip cases, including positive nonunit strides and non-divisible bounds |
| Static rotate domain | Every valid count 1..31 / 1..63, both OR/XOR joins and both operand orders, across all four integer types |
| Register pressure | Up to 37 live values, actual spills, register and stack-only execution |
| Preserved unit-step behavior | 38 generated ELF byte-parity checks against frozen R297 |
| Deliberately unsummarized programs | 28 generated cases plus source dynamic/decreasing/other-width induction controls |
| Capacity boundaries | 6 at/over-limit cases: 1,024/1,025 records and 256/257 variables/blocks; accepted limits execute in both allocation modes |
| Malformed native transport | 156 malformed/truncated/type-corrupt packets across four strict commands; 636 checked rejections |
| Audit packet corruption | 768 one-bit mutations covering every bit of one nontrivial packet rejected |
| Additional proof faults | 43 structural/type/edge/truncation faults and forged nonlinear/effect/trap plans rejected |
| Induction safety guards | 5 zero/negative/wrapping cases retain byte-identical original loop code relative to R297 |
| Source interactions | 21 nested, conditional, dynamic, decreasing, alternate-counter, early-return/effect and full-language control forms |
| Strict-route boundaries | 16 checked rejections for calls, FP, ownership and pair recursion; unified controls execute correctly with route provenance |
| Post-check publication races | 16 deterministic competitors create a file/link/dangling link/directory after the initial check |
| Publication aborts | 4 kill-before-commit and 4 resource-limited partial-write aborts; no visible partial artifact |
| Distinct concurrent producers | 4 rounds across ELF/SSA/allocation/loop outputs, exactly one complete valid winner |
| Filesystem names | 20 cases including spaces, UTF-8, newlines, NAME_MAX, NAME_MAX+1 and missing parents |
| Historical compatibility | Full inherited gates and all 35 historical compiler suites passed |

The generated programs keep original input values and materialized signatures
live together across loops, then check full-i32 signatures, including EOF.
They emit every accumulator and induction bit as bytes, preserve the final
predicate, and check effects and trap prefixes. Inputs include zero/nonzero,
high byte values, partial input and EOF. Coefficients include immediate and
sign-extension boundaries; the four integer types exercise wrapping behavior.

Independent oracles include Python arithmetic, modular matrices, finite-state
cycle detection for huge bit/rotate loops, the canonical SSA interpreter,
frozen R296/R297 executables and mature native controls. Agreement between
shared compiler routes is not used as the sole semantic oracle. Potentially
nonterminating wrapped induction is compiled and checked against unchanged
R297 emission; it is not assigned a fictional finite expected result.

The allocation verifier also performs tens of millions of repeated invariant
checks. Those are not tens of millions of different features. Mutation coverage
is finite: 768 single-bit corruptions of one packet are not exhaustive coverage
of every possible packet. Resource-injected SIGKILL/SIGXFSZ aborts are deliberate
and distinct from the malformed-input corpus, which rejects without observed
native crashes or partial publication.

The coverage matrix contains five contracts and eight testing dimensions.
Its schema check validates bookkeeping only. The semantic scripts must pass.
Uncovered dimensions remain listed rather than being declared complete.

## Fresh, finite performance check

Four unsigned linear-congruential loops use strides 3 and 7 and check both
full-width accumulator and exact final counter. Measurements ran on an AMD
EPYC 9V74 host with GCC 14.2.0, 32 warm randomized interleaved rounds plus two
warmups. They include process startup and one input syscall. GCC -O2/-O3 use
freestanding baseline-ISA C, compact ELF, no libc or unwind metadata. Raw
samples, P95, ELF/text sizes and compiler versions are published.

| Kernel | R298 ms | R297 ms | Fastest GCC ms | GCC / R298 | GCC-ratio bootstrap 95% interval |
| --- | ---: | ---: | ---: | ---: | --- |
| lcg32_stride3 | 0.283 | 1.133 | 1.119 | 3.96× | 3.53–4.32× |
| lcg32_stride7 | 0.327 | 0.670 | 0.658 | 2.01× | 1.53–2.16× |
| lcg64_stride3 | 0.307 | 1.085 | 1.069 | 3.48× | 3.26–3.80× |
| lcg64_stride7 | 0.338 | 0.710 | 0.661 | 1.95× | 1.59–2.16× |

All four pass the selected criterion: a 95% paired-round bootstrap interval
fully above a 5% practical-equivalence band, using 2,000 deterministic
resamples. This is a host/sample estimate without multiple-comparison or
cross-host guarantees. Clang has no executable driver here and remains
unmeasured. These four gains do not replace the broader historical R297
scorecard or erase its losses/unresolved cases. No new whole-toolchain,
peak-RAM, cold-cache, library or universal competitor claim is made.

## Reproducibility and release contents

The release contains the complete compiler, assembly sources, libraries,
retained native references, tests, source patch, standing testing requirements,
coverage matrix and raw benchmark/test evidence. Source patch application to
the exact published R297 baseline and rebuild of all seven executables are
checked against R298. The final external audit records clean extraction,
archive integrity, manifest/link/pin verification, the complete regression
rerun and seven byte-identical rebuilds. Internal checksums are unsigned
consistency records; the separate archive digest identifies this artifact.

```sh
sh tools/development/rebuild_r298.sh
./kru cfg-native input.kru output.elf
./kru emit-cfg-ssa input.kru output.kssa
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-loops input.kru output.klop
python3 tools/verification/verify_loop_summaries298.py output.kssa output.kreg output.klop
sh tools/development/run_r298_checks.sh --full
python3 benchmarks/r298/stride_compare.py
```

Use distinct output names. Preserve Unix executable modes and symlinks when
extracting. The native publisher fails closed on unsupported filesystems.
`--quick` still runs the complete new adversarial suites; `--full` additionally
runs the full inherited historical gate.

## Remaining work

General source-to-SSA lowering across arbitrary functions/CFGs, call-aware
allocation/spilling, ownership and aggregate/FFI ABI parity, complete FP and
debug parity, CPU-adaptive optimization across generations, broad QEMU testing
and native self-hosting remain incomplete. The mature compiler remains needed.
Dynamic/decreasing induction, other induction types and arbitrary loop bodies
execute through their existing supported paths but are not claimed as newly
summarized. Untested dimensions stay blocked. Tough, varied tests and independent
checks are now a continuing release requirement, not a claim of infallibility.
