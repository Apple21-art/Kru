# Kru R258 — Configurable SSA graph capacity

The freestanding GNU-assembly compiler now accepts `--ssa-nodes` and `--ssa-edges` in `tools/development/rebuild_r258.sh`. Defaults are 131072 SSA nodes and 524288 SSA edges. Explicit expanded profiles are 262144 or 524288 nodes, with 1048576 or 2097152 edges. `--ssa-kib` remains the strict separate memory-commit ceiling: graph blocks are reserved virtually, with 64 KiB node/edge pages committed on demand. The hash-table size and BOTH reaching-definition lookup paths now agree with the selected profile. Rebuilt compilers remain 131792 bytes in tested configurations.

**Limits remain:** This setting does not lift the source frontend record cap, 32767-record strict SSA lowering limit per function, source language/aggregate support gaps, fixed ABI layouts or the legacy-retirement gate. Larger profiles may reserve additional virtual address space or consume more RAM on large graphs. The legacy compiler is not removed. For reproducible tests run `python3 tests/r258/test_capacity_profiles.py` and `python3 tests/r258/test_arithmetic_oracles.py`.

The R258 graph hash shift scales with table size (15, 14, or 13 bits); the key mixing, epoch, and probing layout are otherwise retained. No optional AVX instruction is unguarded by a runtime CPUID/OS state check. The native compiler and generated artifacts still use only Linux syscalls.
