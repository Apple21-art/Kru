# R58.14 — Native assertion subset implementation note

The existing Revised 6 Codex defines `assert(condition)` and `assert_equal(a,b)` as test facilities and `panic()` as a primitive for unrecoverable errors. R58.14 implements bounded statement forms of these same identifiers in the normal native source compiler:

```
assert(<integer condition>)
assert_equal(<scalar value>, <same-type scalar value>)
panic()
```

The failure behavior uses the current native checked-arithmetic panic (status 101), not the full expected/received diagnostic contract. `assert_error(expression)`, automatic test discovery and runner semantics, rich error values, and first-class `bool` remain future work. The original Codex is **not** weakened to match this subset. The concise `ret` syntax and strict explicit type rules remain unchanged.
