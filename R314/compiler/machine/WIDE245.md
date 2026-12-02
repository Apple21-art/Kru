# Kru R245 — native 32-bit IR structural inspection

R245 adds a no-narrowing `--inspect-ir32` mode to the freestanding x86-64 compiler, and the pinned public `kru inspect-ir32 PACKET.krir32` command. It reads existing `KRMIR242`/`KRMTYP42` packets directly, retaining u32 record numbers, value counts and operand fields instead of converting them to 16-bit Machine IDs first.

The inspection pass verifies magic, all lengths, contiguous function ranges, nonempty functions, parameter-count bounds, reserved fields, lexical depth range, a final return opcode in each function, typed trailer agreement, return and parameter tag ranges, per-function wide register type arrays, zero sentinel and optional exact string trailer length. It reports total functions, total Machine records, maximum register type-table length and maximum operand field, with O(1) additional memory. It performs byte-access checks before dereferencing variable-length data and never opens an output file.

**This is NOT full IR semantic verification.** It does not prove SSA reaching definitions, value types for each opcode, CFG target legality, ownership, escapes or native codegen. `wide-build` still safely rejects unsupported wide IDs, more than 65,535 legacy packet records and more than 32,767 records per lowered function. Thus inspecting a large packet successfully is not evidence it can run.

Usage:

```sh
./kru emit-ir32 source.kru source.krir32
./kru inspect-ir32 source.krir32
./kru-wide180 source.krir32 /dev/null --inspect-ir32
```

The built-in input profile must be large enough to hold the packet; change that explicitly with `sh tools/development/rebuild_r245.sh --input-mib 16`, or another supported capacity. All of the original native execution, SIMD and IR32 lowering functionality is retained.

Production implementation: `wide245_ir32_inspect.S`, `wide179.S`, `commands165.S` and `driver75.S`. Testing: `tests/r245/test_native_ir32_inspect.py`. Benchmark runner and samples: `benchmarks/r245`.

Next prerequisite for truly unrestricted codegen: a native 32-bit Machine record layout through CFG/PHI verification, instruction selection, allocator/spill locations, debug locations, ELF fixups, and dynamic SSA scratch arenas. The structural inspector must not be confused with that architectural migration.
