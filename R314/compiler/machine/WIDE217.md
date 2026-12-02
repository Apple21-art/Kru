# WIDE217 — Explicit Owned-Parameter Contract

R216 supported scope-bound owners and owned returns but did not provide an
explicit ABI-level transfer of cleanup responsibility **into** a function.
R217 adds this source-only metadata and checked lowering:

`fn consume(own buf:buffer)->i32 { ret buf[0]; }`

Callers must pass `consume(moveown(owner))`. The old local becomes
unusable at compile time, while `ws217_register_formals` schedules the
callee's release at its outer lexical block. This reuses `ws216_move_initializer`
for source-local provenance/tombstones and `ws_defer_emit_from214` for LIFO
cleanup. An owned parameter may subsequently be forwarded or returned as
`->own buffer` from that function's outermost lexical scope.

**New source metadata:** `ws217_argown` — 4096-byte array, 256 function
ordinals × 16 argument positions; ordinary byte false/true. No new Machine
record tags, CPU instructions, or runtime library are needed for this ABI.

**Limitations:** no arbitrary expression-moves, borrowed-to-owned coercion,
conditional cross-scope moves, whole-program alias analysis or FFI ownership
contracts. Runtime descriptor revocation remains essential for stale aliases.

**Tests:** `tests/r217/native_owned_parameters.sh` and
`tests/r217/native_arity_differential.sh`, then the inherited full native
regression chain in `tools/development/rebuild_r217_native.sh`.
