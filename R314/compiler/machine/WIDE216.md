# WIDE216 — CFG returns and local owner moves

R216 extends the R215 source compiler. No wire opcode, SysV ABI, ELF layout, or generated runtime was changed.

- `ws216_verify_owned_returns`: BFS on 12-byte source Machine records, op 6 terminal; op 7 branch; op 8 two successors; all others fall through. Reject a reachable function-end sentinel. The additional terminal return when needed uses an existing, typed return ID and is proven unreachable.
- `ws216_move_initializer`: `own dest:buffer=moveown(source)` is accepted only when `source` is a live same-scope `own` local. Original deferred release kind is set to -1 (no-op); source tag/index tombstoned; new local registers a fresh deferred release. Cross-scope and borrowed transfers fail closed.
- `ws_stmt` recognizes `{` directly, so `ws_block` handles standalone lexical blocks with unchanged stack/owner/defer behavior.
- The owned-return helper and verifier do not perform whole-program provenance or side-effect proofs. Unsafe deferred revocation is still trapped by R213's root descriptor checks.

Test: `sh tests/r216/native_cfg_owned_returns.sh` and the inherited native chain.
