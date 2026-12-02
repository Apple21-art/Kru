# Private paired R157 study

258 cases fixed before timing from qualified R156; includes its predefined
16-case large-quarter/half quotient family. Five seeds xfive paired trials,
12ms native target batches,two calibration rounds,CPU0,CLOCK_MONOTONIC_RAW.
Each implementation uses the same indirect-call observer;all full outputs are
compared with GMP6.3 after each batch. GMP mpn legal-input contract differs
from checked Kru ABI;setup/allocations are outside timing. IDs0R156,1R157,
2GMP,3R157A/A. Source/hash/host/boot/raw samples and losses retained.
Student-t95% onfive seed mean paired-log-ratio blocks,df4;approximate independent
normal means,no multiple-testing correction,family CI or physical replication.

```sh
mkdir -p build/r157
./kru bigint53-object build/r157/pinned.o
ld -shared -o build/r157/pinned.so build/r157/pinned.o
cp benchmarks/r157/r156-baseline.o build/r157/baseline.o
ld -shared -o build/r157/baseline.so build/r157/baseline.o
export KRU_BENCH157_EVIDENCE=evidence/r157/replay
python3 benchmarks/r157/study.py
python3 benchmarks/r157/analyze.py
```

Development only:GCC/binutils/GMP6.3;no production dependency. Choose a new
result directory to avoid mixing windows. No emulated CPU timing,cold-cache,
energy or RSS claim. The counter comparison is separate and requires R156
source beside R157;it reports work counts,not cycles.

Exploratory helper-only data is separate: evidence/r157/submul-raw.csv and
submul-manifest.json. Seven trials per size, one deterministic operand seed,
12ms old-kernel calibration target; no confidence interval/physical replication.
GMP's wrapper includes the required top-limb subtraction to match Kru's operation.
Rebuild with GCC-O2 on submul.c plus assembled submul-baseline.S and
runtime/bigint53/submul157.S, linking the named GMP6.3 runtime. Baseline/helper
source hashes and observer hash are retained. Do not pool it with full-call data.

Capability-cache cold diagnostic (not process or hardware cold):
`KRU_BENCH157_COLD_EVIDENCE=evidence/r157/cold-replay python3 benchmarks/r157/first_call.py`.
It reconstructs its own pin,remaps each helper25times,checks full outputs,and
reports first mapped call plus64warm calls. Never overwrite earlier samples.
