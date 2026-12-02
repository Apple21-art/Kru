# Kru R291 — two ordered runtime reads in native source-to-Machine lowering

Opt-in, assembly-only experimental `KCFG284!` **version 4**. The source
frontend's two `getc()` effects become two Linux reads in lexical order;
the resulting signed i32 values occupy distinct typed SSA slots and may be
compared with all six signed relational/equality operators. Versions 2/3
remain byte-for-byte compatible with R289/R290 for supported sources.

```sh
sh tools/experimental/r291/rebuild.sh
sh tools/experimental/r291/build_source.sh tests/r291/dual_compare.kru /tmp/dual291.elf
printf '\003\002' | /tmp/dual291.elf | od -An -tu8  # 7
printf '\002\003' | /tmp/dual291.elf | od -An -tu8  # 10
sh tools/experimental/r291/run_regressions.sh
```

Version 4 reuses the 56-byte version 3 header. At offsets 40 and 44 are the
**first** and **second** source-order read slots, at 48 the comparison mode
(9 equality; 12 second < first; 13 first < second), and at 52 the boolean
inversion bit. Unlike v3, the second slot is populated by a second runtime
`read(0, ..., 1)` and is not a constant. Each read widens its unsigned byte
(0..255); EOF is `-1`; Linux read errors are preserved as negative values,
as in R290. The input buffer scratch slot is reused *after* the first value
has been stored to its independent SSA slot. Both input slots are protected
from Machine instruction redefinition and validated against the native PHI
layout. Unsupported expressions, unconsumed reads, loops, calls, nested joins
and effect reorderings fail closed (exit 64, zero output).

The production `kru build` path, production backend pin, and preexisting
versioned compiler generations are preserved. Rebuilds take the common
kernel lock and publish the bridge and emitter as a single pinned generation.
This is not complete source CFG lowering, full ABI handling, or self-hosting.
