# Kru R285 experimental native SSA last-use + RHS register reuse

This assembly-native tool takes bounded `KCFG284!` v2 packets from stdin and
emits a fully linked ELF to stdout. It is **not** the production Kru compiler.

The instruction list can omit dead stack stores when SSA liveness permits,
reuse the previous RAX/XMM0 result and avoid reloading identical RHS operands
held in RCX/XMM1. The latter caches are reset at each generated predecessor
basic block; all observable/PHI values remain spill-backed.

From the kit root:

```
sh tools/experimental/r285/rebuild.sh
python3 tests/r284/test_native_ssa_machine.py tools/experimental/r285/kru-ssa-machine-r285
python3 tools/experimental/r285/test_liveness.py
python3 tools/experimental/r285/test_rhs_cache.py
```

No source-level SSA-to-Machine compiler, general register allocator, calls,
arbitrary CFG, or safe legacy retirement is claimed.
