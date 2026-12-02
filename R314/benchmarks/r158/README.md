# Private R158 numerical comparison

Final matrix266cases: all258 R157 shapes plus8 declared irregular holdouts.
The16 inherited large-quotient cases and8holdouts run first;none are discarded.
Five input/layout seeds xfive rotated paired trials,20ms target,two calibrations,
CPU0,CLOCK_MONOTONIC_RAW plus CLOCK_THREAD_CPUTIME_ID. Every full product or
quotient/remainder is checked against GMP6.3 after every batch.

All implementations share the same output,remainder and scratch backing addresses
within each seed. Five seed-dependent cacheline offsets vary placement. Old/new/
A-A use the same batch count;GMP calibrates separately. Each Kru call receives
its own documented scratch capacity from its query,though backing allocation
covers the maximum. Thus scratch requirements differ while virtual base does not.
No peak-RSS comparison is inferred from this benchmark.

IDs0R157,1R158,2GMP,3R158A-A. GMP mpn assumes valid inputs while Kru validates
its native ABI. Setup/allocations are outside timing. Student-t95% onfive
seed mean-log-ratio blocks,df4;no multiplicity adjustment or family intervals.
Noisy A-A outcomes and all losses remain. No compiler/NumPy/universal-CPU claim.

The interrupted194-case AMD window and246-case earlier Intel window used the
original separate-buffer observer (paired-original.c);those manifests/raw files
are retained as incomplete historical experiments,not pooled with final data.
Padding/alignment pilots were inconclusive and are not integrated.

```sh
mkdir -p build/r158
./kru bigint53-object build/r158/pinned.o
ld -shared -o build/r158/pinned.so build/r158/pinned.o
cp benchmarks/r158/r157-baseline.o build/r158/baseline.o
ld -shared -o build/r158/baseline.so build/r158/baseline.o
KRU_BENCH158_EVIDENCE=evidence/r158/replay python3 benchmarks/r158/study.py
KRU_BENCH158_EVIDENCE=evidence/r158/replay python3 benchmarks/r158/analyze.py
```

Choose a new evidence directory. Development GCC/binutils/GMP are not production
dependencies. Inspect the manifest for actual host/compiler/identities.

A separate fixed-workspace frontier uses8declared shapes/budgets plus4both-fit/
neither-fit controls,5input blocks x3rotated single-call trials. Common buffers
and matched ctypes overhead are included; Python exact divmod is outside timing.
This is R157 versus R158 under the SAME provided scratch,not a constrained-GMP
or total-process-RAM comparison. See budget.py and budget-manifest.json.
