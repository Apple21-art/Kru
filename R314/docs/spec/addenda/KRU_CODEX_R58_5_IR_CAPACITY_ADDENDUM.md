# KRU Codex Revised 6 — R58.5 Native IR Capacity Implementation Addendum

**Status:** Implementation-specific bound and serialization update. This addendum is not a change to the semantics of Revised 6 numeric operations or language syntax.

The current native compilation unit supports 32 functions and at most 511 instruction records in its existing eight-byte HIR/Machine representation. It raises the former aggregate record limit of 255. Virtual registers remain byte-sized and lowering may consume additional records for PHI copies, call staging or other necessary operations.

The current canonical SSA wire format carries the eight-byte magic `KRSSA058`. SSA node IDs are 1..511, parameter IDs begin at 1024 with 16 reserved parameter IDs per function, and PHIs begin at 2048. Synthetic CFG entry is predecessor index 511. A reader **must not** interpret a `KRSSA037` stream as `KRSSA058`; it must reject or use an explicitly distinct legacy decoder.

The Codex still requires a fully generalized native type system with independent canonical type IDs on values, PHIs, memory operations and calls; complete type checking and diagnostic provenance; generalized ABI lowering and scalable register allocation; and native source integration of numeric libraries, aggregates and ownership. R58.5 implements none of those broader requirements. It is a bounded preparatory scale-up with tests and pinned first-party executable stages.
