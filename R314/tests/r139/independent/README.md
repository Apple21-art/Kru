# Portable independent production probes

The reviewer originals and exact identity-specific results are preserved in evidence/r139/independent_review. These copies only adapt paths/workdir setup for rerunning; they are development tools, not normal build dependencies.

From the release root, with GNU binutils available:

```sh
python3 tests/r139/independent/review.py
python3 tests/r139/independent/ir-probes.py
python3 tests/r139/independent/next-pred-probe.py
python3 tests/r139/independent/graph-probes.py --ssa /path/to/prior/ssa.elf
python3 tests/r139/independent/graph-probes.py --compare
```

Outputs default to build/r139-independent-review; KRU_REVIEW_WORK overrides that directory. The graph first command records prior canonical outputs; the second compares current SSA/Machine bytes/status against them. The helper probe assembles the ledger, locates next_pred bytes and requires them to occur uniquely in the released native image before executing those exact bytes. Python/Ctypes and binutils are development-only tools.
