# Private paired R156 study

258 cases fixed before timing from qualified R155; includes its predefined
16-case large-quarter/half quotient family. Five seeds xfive paired trials,
12ms native target batches,two calibration rounds,CPU0,CLOCK_MONOTONIC_RAW.
Each implementation uses the same indirect-call observer;all full outputs are
compared with GMP6.3 after each batch. GMP mpn legal-input contract differs
from checked Kru ABI;setup/allocations are outside timing. IDs0R155,1R156,
2GMP,3R156A/A. Source/hash/host/boot/raw samples and losses retained.
Student-t95% onfive seed mean paired-log-ratio blocks,df4;approximate independent
normal means,no multiple-testing correction,family CI or physical replication.

```sh
mkdir -p build/r156
./kru bigint53-object build/r156/pinned.o
ld -shared -o build/r156/pinned.so build/r156/pinned.o
cp benchmarks/r156/r155-baseline.o build/r156/baseline.o
ld -shared -o build/r156/baseline.so build/r156/baseline.o
export KRU_BENCH156_EVIDENCE=evidence/r156/replay
python3 benchmarks/r156/study.py
python3 benchmarks/r156/analyze.py
```

Development only:GCC/binutils/GMP6.3;no production dependency. Choose a new
result directory to avoid mixing windows. No emulated CPU timing,cold-cache,
energy or RSS claim. The counter comparison is separate and requires R155
source beside R156;it reports work counts,not cycles.
