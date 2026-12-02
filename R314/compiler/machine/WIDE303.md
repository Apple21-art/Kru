# Native scalar module lowering

The source parser and IR32 directory decoder feed a separate typed SSA graph for each function. A reserved entry pseudo-instruction precedes formal definitions. Branches target normalized record indices within their original function. A call expands to argument uses in reverse order and a result definition carrying the checked callee ordinal. Every function is checked before publication, including functions unreachable from the entry. An undefined use in a reachable predecessor is diagnosed. The mature machine emitter is never called by this route.

## Supported profile

The shipping budget accepts up to 4,096 directory functions and 16 integer arguments per function. The entry has no arguments. Types are i32, i64, u64 and u32. The R294 integer operation and byte-I/O subset applies. Per function, the limits are 1,024 normalized records, 256 source virtual registers and 256 CFG blocks. The entry marker, formal definitions and expanded argument records count against the normalized limit. The aggregate output limit is 8 MiB. The source parser and its earlier transport stages have additional independent limits. Capacity tests use IR32 where stated.

## Register allocation and calls

The interval allocator indexes the next volatile clobber at each read/write phase. Incoming R8 and R9 are reserved until their formal arguments are read. Argument staging may overwrite them and a call may destroy R8, R9 and R10. Each interval remains eligible for the volatile registers whose clobbers it excludes. Callee-saved registers in use are saved once on entry and restored on return. Spilled values and byte I/O use a per-invocation R12 frame. A spill-free single-block leaf with register-only inputs and no calls or byte I/O needs no local frame.

The first six integer arguments travel in System V integer registers. Stack arguments use eight-byte slots and the caller aligns its stack to 16 bytes before CALL. Stack padding is reclaimed on return. An adjacent return of the exact call definition can transfer directly when the caller's incoming stack area accommodates the callee. Outgoing argument values are captured before stack slots are reused. Self-tail calls can re-enter the formal definitions in the current frame. General recursion uses ordinary machine calls and has a finite process-stack limit.

## Audit interchange

For a module all three inspection commands return a little-endian KSMD303! container.

| Field | Layout |
|---|---|
| Header | 8-byte magic, u32 version 1, u32 kind (2 SSA, 3 allocation, 4 loop plans), u32 function count |
| Directory | Per function, four u32 fields holding argument count, return type tag, absolute payload offset and byte length |
| Payloads | One KSSA294!, KREG295! or KLOP297! payload per function, in directory order |

In the SSA payload op 243 introduces the synthetic entry. Op 240 defines the formal with the immediate argument index. Op 241 consumes use A and encodes (arity << 8) plus the argument index in its immediate. Op 242 defines the call result and carries the callee ordinal in its immediate. These operations originate in the checked decoder. Raw input containing their encodings is rejected. A standalone no-call function retains its previous export format and generated instruction selection.

KREG295! frame bytes cover locals and alignment padding. Callee-saved pushes are separate. A zero local frame is possible. R12 is saved for a framed function. A single-function audit without calls retains its original process-entry convention.

The format exposes module inspection and offers a shared IR32 input to frontend authors. A linkable function library, variadic calls, callbacks, aggregate or floating-point argument classification, debug info and unwind data are outside the direct module profile.

## Executable footprint

Module code starts immediately after the ELF header and its two program headers at offset 176. The compiler counts byte-input and byte-output sites separately. When a module contains at least three sites of one kind, those sites call one shared instruction sequence. Counts include syntactically present dead sites. The helper uses the active invocation's byte-I/O slot, preserves persistent allocated registers and propagates the syscall result. Modules retain a non-executable stack and a read/execute load segment.
