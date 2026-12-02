# R248 wide-native: activation frames and basic-block type checking

- Direct source or `KRMIR242` input through `./kru wide-native`.
- Acyclic forward-call packets retain R247's disjoint global banks and exact native codegen.
- Any self/backward call conservatively selects activation-local frames for all functions in that packet. Small frames are stack-backed while under a guarded 512 KiB budget. Oversized/deep frames use per-activation anonymous `mmap` and are `munmap`ped at function exit.
- Shared global mapped bank is now only argument staging on reentrant paths. Calls copy incoming arguments into private activation frames before reading or changing locals.
- SSA-like validation uses a global unconditional-prefix definition bitmap and sparse 32-bit per-register epoch stamps at basic-block boundaries; it remains conservative at CFG joins and is **not** full SSA PHI analysis.
- Wide scalar numeric support adds tag 10 f64 with SSE2 add/sub/mul/div, ordered comparisons rejecting unordered NaN comparisons, and internal typed calls. No full external ABI or libm yet.
- Existing source frontend and other unsupported IR instructions remain bounded or explicitly rejected.

See `Kru-R248-Engineering-Report.md` and `tests/r248/test_recursive_float.py` for executable examples and test coverage.
