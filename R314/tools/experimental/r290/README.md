# Kru R290: native runtime-input branch lowering (experimental)

This opt-in development path lowers real Kru source `if` decisions dependent on
`getc()` into a native x86-64 executable. It **does not change `kru build`**.

```sh
sh tools/experimental/r290/rebuild.sh
sh tools/experimental/r290/build_source.sh tests/r290/runtime_gt.kru /tmp/hello290.elf
printf '\001' | /tmp/hello290.elf | od -An -tu8  # 7
printf '\000' | /tmp/hello290.elf | od -An -tu8  # 10
sh tools/experimental/r290/run_regressions.sh
```

The executable prints **one raw little-endian u64** to stdout and exits 0;
the mature compiler instead typically returns its result as an exit status.

## Supported v3 source subset

- One source `fn main()->i64` or `u64`, no arguments; at most one structured
  forward `if` (with optional `else`) and final scalar return.
- One `getc()` read in the pure entry block, optionally copied to an `i32`
  source local; compare that value directly with a signed `i32` constant.
- Comparisons: `getc() > C`, `< C`, `== C`, `!= C`, `>= C` and `<= C`, or equivalent
  comparison with an immutable copied `i32` local.
- The existing bounded R289 arithmetic in both arms, with independent
  predecessor-specific SSA identities and PHI transfer scheduling.
- Zero input bytes return `-1` at EOF. Other read errors preserve the negative
  Linux errno; comparison is interpreted as signed within the supported range.
- Outputs use compact RX ELF with a separate non-executable stack.

**Not supported:** repeated `getc()`, source loops, nested or sequential
branches, runtime arithmetic on input, functions/calls,
aggregate or pointer arguments, effects besides this single read, or full
scalar-ABI source lowering. Unsupported programs exit 64, with no candidate
Machine packet published. Existing v2 pure-source behavior is unchanged.

## Packet contract

`KCFG284!` version 2 remains accepted byte-for-byte. Version 3 extends the
40-byte v2 header by 16 bytes; all offsets are little-endian u32:

| Offset | Meaning |
|---|---|
| 40 | 1-based SSA/stack slot receiving the runtime input |
| 44 | 1-based constant signed comparison threshold slot |
| 48 | comparison mode: 9 equality, 12 constant less than input, 13 input less than constant |
| 52 | inversion bit (0 or 1); other bits rejected |

Slot initializers begin at offset 56 (rather than 40). The existing true/false
operation tables and `KMCF282!` PHI packets follow unchanged. The emitter
validates all indices, types, distinct locations, reserved bits, and operation
uses before emitting any ELF bytes. Dynamic input/threshold slots may not be
redefined by branch arithmetic. Every accepted runtime source compiles to a
real Linux `read` syscall and a signed comparison before branch dispatch.

## Versioned experimental tool publication

`rebuild.sh` holds the shared `.kru-build.lock`, assembles both native tools in
isolation, tests both runtime outcomes and v2 byte identity, then publishes
both tools under `generations/<contenthash>/`. Finally, a single `CURRENT`
text file is atomically renamed to select the complete generation.
`build_source.sh` reads that file **once** and pins that immutable generation
through the entire source-to-ELF transaction. A failed translation does not
create the target ELF, and existing targets are never overwritten.

This gives cooperative read/write consistency and rollback before pointer
publication. It is **not** a fully durable power-fail-safe transaction: no
explicit fsync protocol is implemented.

Python runs offline for testing only. The production source-to-native pipeline
remains assembly-native and syscall-only; no C, LLVM, GC or JIT runtime.
