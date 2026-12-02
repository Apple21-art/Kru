# R159 native-library comparisons (private)

Use GCC13.3/binutils2.42 for reproducible native origination; GMP6.3, Python3.12,
LLVM18 for development checks. No production dependency is added.

From project root, with tools/dependencies available:

```sh
python3 tools/development/candidate159.py candidate
./kru bigint53-object build/r159/pinned.o
ld -shared -z noexecstack -o build/r159/pinned.so build/r159/pinned.o
cp benchmarks/r159/r158-baseline.o build/r159/baseline.o
ld -shared -z noexecstack -o build/r159/baseline.so build/r159/baseline.o
KRU_BENCH159_EVIDENCE=evidence/r159/replay python3 benchmarks/r159/study.py
KRU_BENCH159_EVIDENCE=evidence/r159/replay python3 benchmarks/r159/analyze.py
```

Use an unused evidence directory. Existing complete CSVs are retained on exact
manifest-matched resume; never mix builds/hosts. Five seeds xfive rotated paired
trials,20ms target. Same output/remainder/work addresses and equal old/new/A-A
batch sizes. Candidate and baseline receive their own queried capacity; backing
storage covers maximum. GMP mpn legal-input API differs from checked Kru ABI.
All full outputs checked after each batch; no allocation inside Kru API.

`budget.py` is a separate same-public-scratch-budget experiment, five input blocks
xthree rotated single-call trials with ctypes overhead. Copy to a new experiment
and use an unused output directory for replay: it intentionally refuses to
replace an existing result. No GMP memory, totalRAM, energy, startup or all-CPU
claim. Python exact divmod is outside its timer.

Per-shape Student-t95% intervals use5seed mean paired-log blocks,df4; no familyCI,
multiple-comparison correction, hardware replication or energy counters. A/A
controls retained. Full suite and reviewer execution precede performance timing.
Source compiler parity/NumPy claims require different end-to-end workloads.
