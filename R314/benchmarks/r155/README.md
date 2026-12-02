# Private R155 paired native arithmetic study

Run `python3 tools/development/candidate155.py candidate` for a development
candidate; normal production uses pinned first-party object reconstruction.
For the final study reconstruct `./kru bigint53-object build/r155/pinned.o`,
link pinned.so with `ld -shared`, copy r154-baseline.o into build/r155/baseline.o
and link baseline.so. Then run `python3 benchmarks/r155/study.py` followed by
`python3 benchmarks/r155/analyze.py`. GCC/binutils/GMP6.3 development tools only.
The baseline raw object is frozen experimental input, not an installed dependency.

cases.json fixes 258 shape/mode/normalization tuples: inherited 80 multiplication
and42division shapes in both scratch modes plus longer word and unnormalized
cases,24 frozen half-quotient boundary holdouts and16large-quarter/half checks. Five independent input seeds,three trials,two calibration rounds,8ms target
native batches,CLOCK_MONOTONIC_RAW,CPU0; random rotation/direction of all four
indirect implementations. Full products and quotient/remainder buffers checked
against actual GMP6.3 after every timed batch. Comparator mpn assumes legal inputs;
Kru's public ABI still checks capacities and aliases. Setup/allocations excluded.

IDs:0R154,1R155,2GMP,3identicalR155A/A. 5000 paired bootstrap resamples over five
seed ratios of within-seed trial medians,95% percentile intervals,no multiplicity
correction. Family geomeans are descriptive point estimates,not universal wins.
No physical cold cache,energy,hardware-counter or peak-RSS claims. QEMU results
elsewhere are compatibility only. Complete evidence keeps all samples and losses.

Measurement recovery: nine raw CSV paths were found empty after first completion;
no cause established. No result is inferred from progress logs. Those exact cases
were replayed with the same frozen object/host/boot/configuration; stdout is now
captured and validated before temporary-file publication. Final analysis uses only
retained complete60-row inputs; measurement-recovery.md records the wider window.

Clean reconstruction/replay (choose a new result directory for another window):

```sh
mkdir -p build/r155
./kru bigint53-object build/r155/pinned.o
ld -shared -o build/r155/pinned.so build/r155/pinned.o
cp benchmarks/r155/r154-baseline.o build/r155/baseline.o
ld -shared -o build/r155/baseline.so build/r155/baseline.o
export KRU_BENCH155_EVIDENCE=evidence/r155/replay
python3 benchmarks/r155/study.py
python3 benchmarks/r155/analyze.py
```
The supplied final measurements live in evidence/r155/final512/. Root/tuning
datasets are prior candidates;identity guards deliberately forbid mixing them.
