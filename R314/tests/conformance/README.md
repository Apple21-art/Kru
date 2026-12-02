# Appendix R / L0–L6 development ladder

`./kru conformance` checks the L0–L6 representative fixtures and the 303-entry machine-readable mirror of the **normative Revised 6 Codex**. This is a development convenience. It does not declare any Appendix R item fully `VERIFIED`. Positive tests (`PASS_WITNESS`) demonstrate only the exact source/target/compiler pair recorded. Future features (`GAP_CONFIRMED_NOT_CONFORMANT`) remain missing: these negative compilation probes are not conformance passes. If a gap probe unexpectedly compiles, it becomes `GAP_CHANGED_REQUIRES_REVIEW`; review correctness before updating its status.

- L0: scalar integer operations and full-width checks;
- L1: joins, loops and observable panic;
- L2: user function calls, recursion and a SysV argument entry;
- L3: static layout and immutable local named structs containing only `i32` fields, with runtime scalar evaluation and value-copy SSA lowering; aggregate parameters/returns, arrays, mutable fields and by-address layout **absent**;
- L4: immutable, lexical, nonescaping local scalar borrows (`let r := ref value`, `r@`) and owner-write conflict checks; reference parameters/returns, mutable borrows, heap and arenas **absent**;
- L5: traits/generics **absent**;
- L6: general runtime strings/full standard library **absent**.

The machine-readable list `requirements/KRU_1_0_REQUIREMENTS.tsv` is **derived** from the existing Appendix R rows, not independent normative text or measured evidence. Its original specified location was referenced in the Codex but missing from the R60 package. To inspect the ledger without native compilation: `./kru conformance --inventory-only`. For test evidence: `./kru conformance --strict-gaps --json build/conformance.json --markdown build/conformance.md`. To regenerate it after reviewing changes in Codex: `./kru conformance --export-inventory --inventory-only`. `./kru test --dev` includes this audit, the existing independent oracles, and optional instruction-decoder comparison if GNU and LLVM objdump are installed.

The tool uses Python *only to test*. The ordinary `./kru build` and native bootstrap still use the same pinned R60 first-party stages, with no host Python/compiler/assembler/linker dependency.

R80 adds a scalar integer-library witness linked to A13/E9/E10. This demonstrates only the implemented math functions, not float math, parse/format, runtime aggregates, or all of L6. It does not promote the Appendix R inventory statuses.
