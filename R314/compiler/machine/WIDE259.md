# Kru R259 — SSA remap capacity and fail-closed correspondence audit

See `Kru-R259-Engineering-Report.md` in the release root. R259 fixes a previously hard-coded node-ID remap table in `wide227_ssa_lower.S` that overlapped scratch metadata for expanded R258 SSA profiles. The table now scales with `R223_MAX_NODES`, and the post-lowering audit validates SSA handles before dereference. The test-only `R259_LAYOUT_PROBE` and `R259_BAD_NODE_TEST` macros are disabled in the release build. Run `python3 tests/r259/test_ssa_remap_profiles.py`. Retirement remains blocked.
