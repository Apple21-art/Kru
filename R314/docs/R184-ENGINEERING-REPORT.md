# Kru R184 — automatic native wide fallback for ordinary source builds

**12 November 2026 · Linux x86-64 baseline · Assembly-native production paths**

## Implementation

The R183 toolchain had two working but disconnected source compilation paths. Ordinary `build`/`fast-build` used the typed HIR→SSA→Machine compiler and rejected valid functions at 254 virtual IDs. An explicit `wide-build` used the wider source-to-Machine path with native assembly optimization and 16-bit IDs. R184 connects those paths in the production native driver rather than adding a scripting shim.

The R184 dispatcher marks **only** `build`, `fast-build`, `run`, `fast-run`, and `check` for capacity-triggered fallback. The original narrow optimizing pipeline is always attempted first, with unchanged flags, stage order and results. The driver creates one anonymous diagnostic file and duplicates it to the child stage's standard-error descriptor. On success it forwards the diagnostics (if any) and publishes the original output. On failure it scans for the exact message `compiler capacity: maximum 254 virtual registers per function` and only attempts wide compilation for source-stage exit status 1 containing that message. All other errors retain their old exit status and diagnostic text. No extra fork/exec of the compiler occurs on ordinary successful builds.

On a verified capacity failure, the driver removes the failed build's staging file, validates the source/output identity already established by the native input guard, verifies `kru-wide180` against its pinned SHA-256, forks that first-party wide compiler, and stages output under a random O_EXCL filename in the destination directory. It requires a regular, nonempty result and rechecks the destination before atomic `renameat`. Failed wide compilation unlinks temporary output and preserves a pre-existing destination. For `check` the generated temporary ELF is discarded after verification, while `run` / `fast-run` reuse the existing execution and exit-status logic (including removal of ephemeral outputs).

**There is no Python or host-toolchain invocation in these compilation paths.** Assembly and a development linker originate the shipped native CLI; production uses only pinned executable images and Linux syscalls.

## Test results

The reproducible shell test `tests/r184/automatic_wide_fallback.sh` passes **54 assertions** and checks narrow failure on a 300-operation dynamic loop, the success and matching output of both ordinary build variants, actual executable results, source checks, run/fast-run exit status, output defaults, explicit run output, unchanged successful narrow output, failed wide retries on unsupported multifuction input, exact retained noncapacity diagnostics, symlink and source alias rejection, no residue in staging paths, checked divide-by-zero traps on both paths, bad-import resolver failures, explicit unfused stage paths, 800/2,000/4,000 dynamic-operation functions, and clean rejection at the wide 4,095-record ceiling.

Inherited R183 native wide-source regression, R182 optimization/trap suites, R180 differential oracle tests, and the R181 native dispatch matrix remain applicable. Existing narrow builds and wide retries are separate timing paths and must not be conflated when reporting compiler throughput.

## Performance and limitations

The rebuilt R184 native CLI ELF is **40,288 bytes**, compared with **36,056 bytes** for R183 (+4,232 bytes). No extra code is linked into ordinary generated executables; the wide backend's pinned image is unchanged. On a small `for`-loop program, 80 alternating warm-cache trials per command on the sandbox reported these median launch-plus-build times: R183 `build` 4.778 ms / R184 4.743 ms, R183 `fast-build` 3.315 ms / R184 3.351 ms. Core placement and CPU frequency were not pinned. These small, noisy differences establish **no meaningful performance gain or regression**. Full raw pairs and methodology are in `docs/evidence/r184/paired_builds.json`.

The successful narrow case pays only for anonymous diagnostic capture and forwarding. No extra compiler is launched and the existing optimization and code generation are unchanged. Source cases that hit the narrow ceiling incur the failed narrow compilation *plus* the native wide source compilation. This buys correctness and compatibility but is not a claim of optimal compilation throughput or the best register allocation on high-pressure code. The wide backend remains stack-first for large functions. Exact CPU model and instruction baselines still need QEMU tests beyond the static ISA gate.

**Not completed:** full-wide typed frontend/HIR/SSA, large multi-function wide source, aggregate ABI and types, source-level memory and I/O, generic source vectorization and multiversioning, debug information, and QEMU matrix execution. A capacity failure involving source features unsupported by the wide frontend still fails and retains the original diagnostic. The R183 explicit `wide-build` remains available for direct use. This release closes the *ordinary CLI routing gap for the verified scalar subset*, not the entire compiler migration.
