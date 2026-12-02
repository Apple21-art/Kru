# R182 compiler optimization evidence

The benchmark files `raw.tsv`, `binaries.tsv`, and `environment.txt` were
produced by `tests/r182/bench_paired.sh`, comparing the archived R181 native
wide backend and R182's rebuilt binary on this same host. The original R181
binary is **not** bundled redundantly in this release. Run:

```
./tests/r182/bench_paired.sh /path/to/R181/kru-wide180 /tmp/r182-evidence
```

`raw.tsv` contains 8 alternating matched pairs per workload with 25 complete
compile/publication processes per batch, using warm filesystem caches and
sequential subprocesses. Timings include launching, source read, verification,
optimization, native emission and output publication, plus a shell unlink per
build. They do not represent a standalone optimizer-pass microbenchmark.
Timing variation matters: look at the individual records, not just the means.
The original and optimized executable return values matched.

`binaries.tsv` records the exact ELF byte lengths and SHA-256 hashes of the
reproduced examples. `environment.txt` records both compiler identities and
host/measurement caveats. CPU is a sandbox EPYC, **not** the user's Ryzen.
No QEMU model execution was possible in this environment. Binary ISA scans are
not a substitute for a successful old-CPU emulation run.
