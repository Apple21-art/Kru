# R261 — Native symbol hash hardening

R260 function and lexical-local indexes now share a lazily initialized 64-bit
seeded native hash with independent per-index masks. See root
`Kru-R261-Engineering-Report.md` and `tests/r261/test_hash_hardening.py`.

The new hash is compilation-private: it changes only compiler-time lookups,
not the machine-code ABI, target ISA assumptions, or output ELF format.

The 32,767-record source limit, nominal aggregates and other legacy retirement
blockers remain; do not broaden those constraints by changing static limits.
