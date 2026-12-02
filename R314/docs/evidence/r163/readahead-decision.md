# Rejected read-ahead experiment

The production loader was not changed. A private candidate issued Linux
readahead(187) for an uncached selected upper proof before reading its payload.
The advisory syscall never authenticated anything and ignored failures.

51 seeded rotated trials per hot/eviction-requested state compared original
R162, R163, R163 A/A, and the private hint on the same CPU, with exact result
and emitted-byte parity. Process wall used ordinary blocking wait and captured
stdout; eviction was POSIX_FADV_DONTNEED advice, not physical cold-storage proof.
Raw samples are in readahead-experiment.json; source delta is retained beside it.

The hint reduced eviction-requested abs from0.637ms (A/A0.622) to0.598ms,
but original R162 was0.543ms. Other cold paths regressed and warm changes were
inside/noisier than A/A spread. Reject the hint rather than adding a syscall
that does not resolve the storage/latency tradeoff. No best sample substituted
for the primary study. Production identity remains the independently reviewed
76cf85a1 loader. Tiny cold leaf startup remains an explicit limitation.
