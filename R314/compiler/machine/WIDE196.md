# Kru R196 — value-granular conservative live-interval register reuse

**Target**: Linux x86-64-v1, freestanding source-to-machine-code. No new target ISA instructions, external linker or runtime dependencies.

R195 assigned a physical register to an entire *recycled frame color*, conflating the distinct virtual values placed there by R194. This release preserves those three existing color-based promotions and then promotes further individual virtual values into the idle portions of those registers, when conservative source-order live intervals prove they cannot overlap.

## Native algorithm

1. `reserve_slot179` records the original dense ID for each virtual ID; per-function versioning and zero initialization prevent stale register assignments.
2. R194 conservatively closes live intervals across backward CFG edges. It explicitly exposes whether this analysis converged; on its fallback path, R196 skips all extra register reuse.
3. R195's original hot-color promotion is run first. Every value belonging to those colors receives an equivalent value-level assignment, preserving the old code and performance choices.
4. The R196 native pass counts distinct virtual-value uses across live instructions, with the R195 16x source-loop heuristic. It considers up to 96 strongest additional values whose weighted score is at least eight. It assigns a candidate to RBX, R14 or R15 only after checking **every already assigned interval** in that register for intersection (closed/inclusive intervals).
5. Unpromoted virtuals retain their R194 frame colors; the frame map is repacked to reserve slots only for colors with at least one unpromoted value. Promoted virtuals retain no mandatory frame home.
6. Existing frame prologues/epilogues save and restore allocated callee-preserved registers. Per-virtual-value register assignments now inform all RAX, RCX and RDX reads and RAX writes; 16-argument calls and buffer syscalls retain the same native ABI.

**Limits**: 3 physical GPRs, 96 additional hot candidates/function, at most 8,192 dense slots, 65,535 virtual IDs and R194's conservative interval analysis. The scoring system is heuristic, not a formal performance optimizer. This is not global SSA, arbitrary register allocation, pointer ownership, a general aggregate ABI, or platform-wide multiversioning. The existing buffer-view pool uses R12/R13 and these are intentionally NOT allocated to user values. No x86 ISA beyond baseline is emitted by this change.

## Reproduce

```
sh tools/development/rebuild_r196_native.sh
KRU_R195_REF=/path/to/unmodified/R195/kru-wide180 sh tests/r196/native_value_reuse.sh
./kru --version
./kru bootstrap
```

`tests/r196/native_value_reuse.sh` verifies output/exit equality with an untouched R195 compiler and includes deterministic stress programs. The R196 engineering report provides measured output, exact verified gates and remaining architectural blockers.
