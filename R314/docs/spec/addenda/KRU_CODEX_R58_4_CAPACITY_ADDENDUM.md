# R58.4 Codex implementation addendum — native function capacity

This addendum records an **implementation capacity change**, not a change to the normative Revised 6 language specification.

In the Linux x86-64 `KRHIR037` / `KRSSA037` / `KRMACH31` pipeline, compilation-unit function descriptor capacity is now **32**. The source `KRHIR037` wire is unchanged: eight-byte magic, 32-bit function count, 32-bit instruction count, packed eight-byte function descriptors, packed eight-byte instruction records. At F=32 and N=255, the maximum serialized HIR length is `16 + 8*32 + 8*255 = 2312` bytes.

SSA reserves value IDs 512..1023 for function parameters, with `parameter_value_id = 512 + 16*function_id + parameter_index`. Function ID 31 and parameter index 15 reach ID 1023; source syntax currently allows only 12 function parameters. Invalid parameter ownership and arity continue to fail verification.

**This is not HIR/SSA V59:** record/register operands are still eight-bit fields, per-value canonical type IDs are absent, and the total instruction-record limit remains 255. The wider, independently typed versioned IR needed for complete Codex implementation remains an outstanding architectural requirement.
