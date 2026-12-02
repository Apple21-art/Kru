# Actual scalar benchmarks

This standard-library Python runner compiles and executes the same six integer
workloads with the current native Kru compiler, GCC `-O2`, optional Clang `-O2`,
and the installed Python interpreter. It measures the programs rather than
estimating performance from source code or executable size.

Run from the repository root on Linux x86-64:

```sh
# Tiny correctness and runner smoke test; not performance evidence.
python3 benchmarks/run.py --quick --trials 1 --warmups 0 --output benchmarks/results/smoke

# Real run: 9 randomized interleaved runtime trials, 1 warmup, 3 build trials.
# Run when other compilation/test/benchmark jobs have finished.
python3 benchmarks/run.py --output benchmarks/results/run-001

# R93: faster 25%-scale workload campaign, still 9 paired runtime trials.
python3 benchmarks/run.py --scale 0.25 --output benchmarks/results/r93-scaled

# Optional build-speed comparison with an unmodified checkout of this release.
python3 benchmarks/run.py --baseline-root /path/to/original/Kru --output benchmarks/results/comparison-001
```

Requirements: Python 3.9+, native executable support (Linux x86-64), GCC, and Kru's checked-in bootstrap assets.
Clang is detected automatically and explicitly reported as skipped if absent.
GNU `objdump`, when installed, enables saved disassembly and a backward-branch
sanity check. No third-party Python packages or downloads are required. The Kru launcher is a native ELF executable, not a Bash script. R93 fixed the historical runner's incorrect `bash kru ...` invocation, which previously prevented it from measuring native releases.

Use a new output directory for each completed run. The runner refuses to
overwrite an existing `results.json`. Options include `--trials` (default 9;
performance runs require at least 7), `--warmups` (default 1), `--build-trials`
(default 3), `--timeout` (60 seconds per subprocess), and `--output`.
`--quick` uses 200 iterations per workload and one build per compiler regardless
of `--build-trials`; it retains the requested runtime trial/warmup counts.
Any compilation failure, nonzero program status, timeout, changing binary hash
across build trials, or missing loop branch during an available disassembly
check fails the run without publishing a completed result set.

| Workload | Default iterations | Operations |
|---|---:|---|
| `lcg` | 2,000,000 | Dependent multiply/add integer recurrence |
| `xorshift` | 2,000,000 | Dependent left/right shifts and XOR |
| `branch_mixed` | 2,000,000 | LCG-driven branch with distinct state updates |
| `branch_periodic` | 2,000,000 | Periodic branch, multiplication and bit mixing |
| `nested_calls` | 1,000,000 | Two helper levels with dependent integer mixing |
| `euclid` | 200,000 | Variable-length Euclidean remainder loops and checksum |

All kernel state is unsigned 32-bit. Arithmetic wraps modulo 2³², right shift
is logical, shift counts are below 32, and division/remainder operands are
nonnegative. Loop counters remain within signed 32-bit range. C uses `uint32_t`
and unsigned constants, avoiding undefined signed overflow. Python explicitly
masks intermediate arithmetic/shifts. Source-level operation order is matched.

The independent Python algorithms in `run.py` calculate the **full 32-bit result**
for seeds 1, 2 and 3. Each generated program checks its full result against the
corresponding oracle value before returning status 0. Kru uses native
`assert_equal`; C and Python return nonzero on a mismatch. Thus a low-eight-bit
process exit-code collision cannot conceal an incorrect checksum. Every
implementation is validated for all three seeds before warmups or runtime
trials. Timed trial seeds rotate among those values, identically across programs
within a trial. Result checking is included in timing.

The seed comes from runtime argument count, preventing the compiler from
assuming a fixed input at compile time. C uses `-O2 -std=c11 -Wall -Wextra`;
all normal helper inlining, loop and branch optimizations are enabled. There are
no noinline attributes, disabled optimization passes or volatile inner-loop
memory traffic. This compares full GCC/Clang -O2 optimization with the current
Kru optimizer, including Kru's remaining lack of a general inliner. A seeded shuffle interleaves all workload/compiler
pairs for every runtime trial. Build order is shuffled per workload/trial too.
Builds finish before runtime timing starts. A fixed RNG seed reproduces the
ordering, not the timings.

The output directory contains:

- `report.md`: human-readable medians, median absolute deviations, ratios, build
  times, versions, scope and limits. Quick reports are marked **SMOKE TEST ONLY**.
- `results.json`: individual measurements, exact commands, checksums, expected
  results, validations, binary hashes, versions, CPU model/affinity/quota, and
  before/after cgroup CPU statistics.
- `runtime.csv` and `build.csv`: raw trial measurements for independent analysis.
- `sources/`: complete `.kru`, `.c` and runnable `.py` inputs for every workload.
- `bin/`: actual generated native executables.
- `disassembly/`: native kernel disassemblies when `objdump` is available. Kru ELF
  files have no section table, so the runner locates the executable ELF entry's
  call to main and disassembles raw x86-64 bytes from that function onward.
  This avoids decoding the startup's inline panic message as instructions.
  C loop-branch counts exclude
  unrelated C runtime functions. Kru requires an unconditional backward jump,
  avoiding a false positive from assertion branches to the panic handler.

The optional `--baseline-root` builds exactly the same Kru sources with an
original compiler checkout, records separate CLI wall times and binary hashes,
and reports original/current median build-time ratios and byte equality. Both
current and original native executables participate in paired runtime trials. This comparison expects
the original checkout to support R58.14 assertions and the same source subset.
All builds include shell/CLI startup and current bootstrap/cache state; they do
not measure a cold machine or isolated internal compiler stages.

Runtime is end-to-end process wall time: subprocess launch, dynamic loader or
Python startup, kernel execution and checksum validation are included. Native
Kru executables are freestanding; C executables use their normal hosted runtime.
Python size means source bytes, while native size means the complete ELF file.
Neither is a memory-usage measurement. Short native kernels can be sensitive to
process startup, and shared CPU quotas/host contention can dominate differences.
The report records these limits; it does not claim CPU isolation, controlled
frequency, statistical significance or broad language superiority. These are
six scalar microbenchmarks, not arrays, floating point, allocation, real-world
application benchmarks or evidence about unimplemented Kru features.

R60 methodology change: earlier R59 reports preserved C helper call boundaries
with noinline attributes. R60 removes that restriction and includes R59 native
programs directly in the paired runtime trial schedule. Compare native versions
within the new run; do not attribute changes between different historical GCC
series to the Kru backend. See [startup methodology](STARTUP.md) for separate
CLI artifact-cache and process-launch measurements.
