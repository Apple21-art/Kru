# R205 — typed scalar System V AMD64 ABI and debug frame locations

Native Machine records remain 12 bytes. Existing source frontend type gates
continue checking each call against the destination function's complete typed
formal signature. The R205 backend classifies each call independently using
`tagptr[callee]` and `argcount[callee]`:

| Machine formal tag | Register bank | Overflow |
|---|---|---|
| `f64` (10) | XMM0–XMM7 | 8-byte stack slots |
| All other scalar/buffer tags | RDI, RSI, RDX, RCX, R8, R9 | 8-byte stack slots |

Overflow slots from both banks are merged in **original argument order**;
stack reservation is padded to 16-byte alignment. Each XMM transfer uses
SSE2 `MOVQ`. Float-returning functions put results in XMM0; callers retrieve
its bits for subsequent typed Machine operations. Other returns use RAX.
The compiler emits a self-contained static PIE, without external C symbols.

In `--debug`, fixed per-virtual-value frame slots are retained (R194 slot
coloring disabled only in this mode). Function parameters are never promoted
out of their homes. Parameter DWARF2 DIEs use `DW_AT_location` with
`DW_OP_breg6 (rbp)`: the exact displacement is recorded once the frame map
has been completed. These locations describe the post-prologue function
body, not prologue/epilogue transitions. Local variable location lists and
unwind information are not yet supported.
