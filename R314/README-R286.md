# Kru R286 — experimental dual-register SSA operand allocation

R286 adds a rebuilt native assembly Machine-SSA emitter under
`tools/experimental/r286/`. It extends R285 with next-use-aware operand
register allocation within the two-predecessor `KCFG284!` test CFG.

The selected R284 production compiler and its seven native executables are
unchanged. See `Kru-R286-Engineering-Report.md` and run
`sh tools/experimental/r286/run_regressions.sh` to validate this increment.
