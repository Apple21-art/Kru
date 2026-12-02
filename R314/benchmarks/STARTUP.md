# CLI builds and executable startup

Run independently of `run.py` after compiler work and concurrent test/build jobs
have finished. Python 3.9+, Bash, GCC, coreutils, and Linux x86-64 are required.
Ordinary Kru compilation still uses its first-party native pipeline; GCC and
Python are comparison/development tools only.

```sh
python3 benchmarks/startup.py --quick --output /tmp/kru-startup-smoke
python3 benchmarks/startup.py --baseline-root /path/to/Kru-R59 \
  --trials 9 --launches 50 --output benchmarks/results/startup-r60
```

Choose a new output directory for every invocation: the harness refuses any
existing path, even an empty directory. `--quick` uses at most two build/startup
trials and two launches per startup batch; it checks the workflow, and its timings
must not be cited as performance evidence. Full runs require at least nine
trials, an even number of launches (default 50), and at least one startup warmup
batch. `--timeout` applies to each child process. R59 is optional, but supplying it
adds its CLI builds and native startup to the same paired measurement schedule.

Three distinct questions are measured:

1. **Warm compiler CLI:** every sample starts a new compiler process and compiles
   the same saved trivial or scalar source. An unmeasured build first populates
   Kru's pinned artifact cache. The timer includes the entire CLI pipeline,
   verification, passes, linking, and waiting for completion. Current Kru and
   R59 receive byte-identical Kru sources; GCC receives the corresponding C
   source with identical checks, compiled with `-O2 -std=c11 -Wall -Wextra`.
2. **Absent Kru compiler artifacts:** each sample uses a fresh copy of the
   production inputs (`kru`, `compiler`, `tools/cli`, `tools/modules`, `runtime`,
   `stdlib`, and `include` when present), without `build/`. Preparing/removing the
   copy happens outside the timer. The timed CLI reconstructs its pinned
   bootstrap and compiler stages and compiles the same source. The original
   compiler installation is never cleared. GCC starts a fresh compiler process
   for every build, but has no corresponding persistent Kru artifact cache; its
   build series is not a matched experiment in empty compiler artifact caches.
3. **Executable process startup:** only the trivial argc bounds checks and exit
   0 run. Kru's `main` uses `argc()`, asserts it is at least 1 and at most 2, and
   returns exactly 0. Every batch alternates argc=1/2 with equal counts. Each
   trial shuffles implementations with a fixed seed while keeping inputs paired.
   Both GCC and Python check the same condition. Every child must exit exactly
   0 with empty stdout/stderr. The scalar fixture is used for build complexity
   and validation, never as a startup workload.

The GCC startup comparison includes both ordinary **hosted** C and a
**freestanding** static C executable. The latter reads argc from the Linux
x86-64 entry stack in a small `_start` assembly declaration, calls the same C
check body, and exits with syscall 60. It uses these additional flags:

```text
-DBENCH_FREESTANDING -nostdlib -static -no-pie -fno-stack-protector
-fno-asynchronous-unwind-tables -Wl,--build-id=none,-e,_start
```

This makes the native startup comparison more informative than hosted C alone.
The ELF layouts and startup code still differ. The C assembly declaration belongs
only to the comparison fixture; no C compiler, host assembler, or host linker
is invoked by the Kru compilation path. Python includes interpreter startup.
The C source is shared between hosted and freestanding builds, selected by the
preprocessor flag; normal optimization remains enabled in both.

All builds are validated using both argument counts outside the build timer.
The scalar source computes 1,000 iterations of wrapping u32 arithmetic and
checks full results against independently computed Python oracle values.
The startup fixture deliberately has no scalar kernel. Native output files are
removed before every measured build, outside the timer, so the comparison does
not mix output creation and replacement. Warmup builds are unmeasured.

The report gives median and median absolute deviation (MAD) separately for every
build source/compiler/cache condition. Startup statistics summarize independent
paired batches: each batch wall time is divided by its launch count, then median
and MAD are calculated across trials. The timer includes process creation, exec,
loader/runtime/interpreter initialization, checks, exit, and parent wait. Batch
wall time additionally includes Python loop/check bookkeeping. Individual launch
timings are also saved; no harness overhead is subtracted. Byte counts describe
complete native ELF files and Python source, which are different measures.

The output directory contains:

- `report.md`: methodology, limits, environment, versions, median/MAD tables.
- `results.json`: exact argv/cwd (including preparation-specific copy paths),
  compiler versions, environment, production/source hashes, validation records,
  raw build and launch measurements, batch measurements, and summaries.
- `build.csv`, `startup.csv`, `startup_batches.csv`: raw measurements.
- `sources/`: exact generated Kru, C, and Python sources.
- `bin/`: outputs from warm and absent-cache builds.

Production input hashes are recorded before and after the run. If they change,
results are saved with an explicit invalidity warning and the command fails;
discard those timings and rerun when compiler changes have stopped. This checks
content consistency, not process isolation. The compiler's own pin checks still
verify its bootstrap/stage bytes.

“Absent cache” refers only to Kru's generated compiler artifacts. The harness
does not drop OS page caches, request elevated privileges, pin CPU affinity, or
control CPU caches, thermal state, host contention, or frequency. Fresh copies
can warm filesystem caches during preparation. Repeated process launches use
ordinary OS caching and are **not hardware-cold startup measurements**. Do not
label these timings “cold hardware” or infer a general language ranking or
statistical significance from them. Build and startup phases are separate; run
on an otherwise idle host and retain the raw evidence with any quoted result.
