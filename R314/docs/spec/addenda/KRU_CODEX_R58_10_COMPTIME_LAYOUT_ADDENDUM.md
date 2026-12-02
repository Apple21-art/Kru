# Kru Revised 6 Codex — R58.10 Native Implementation Addendum

**Normative reference remains Revised 6.** This file records a newly implemented subset; it does not amend or weaken full-language requirements.

## Implemented syntax

```
comptime_expr := 'comptime' '{' constant_usize_expr '}'
constant_usize_expr := unsigned_integer_literal
                     | '(' constant_usize_expr ')'
                     | '+' constant_usize_expr
                     | constant_usize_expr binop constant_usize_expr
                     | 'size_of' '<' layout_type '>' '(' ')'
                     | 'align_of' '<' layout_type '>' '(' ')'
layout_type := reflected_primitive | '[' layout_type ';' constant_usize_expr ']'
binop := '+' | '-' | '*' | '/' | '%' | '<<' | '>>' | '&' | '^' | '|'
```

The expression evaluator follows Kru's existing operator precedence. This grammar is a supported subset; the full grammar and all semantic obligations of Revised 6 are not replaced. The result is `usize` (represented using current `u64` on x86-64).

Arithmetic overflow, unsigned subtraction underflow, division by zero, invalid shift count, and overflowing left shift are compile errors in this evaluator. Array lengths are checked, products must fit `usize`, and layout recursion is bounded to 16. Non-fixed-size and unsupported types are errors. No runtime value access, effects, imports or user function invocation is permitted inside this temporary pure-expression subset.

## Type representation caveat

The primitive registry includes type *layout metadata* for future types, including floats, 128-bit integers, low-precision floats, booleans and Unicode char. R58.10 **does not** enable these types as source operands, call parameters, aggregates or memory values. `size_of<[T;N]>()` is resolved without creating a runtime array and does not imply support for array expressions.

The remaining Codex requirements—generalized canonical type IDs, runtime aggregate layouts, ownership, floating-point operations, ABI lowering, and full first-party self-hosting—are unchanged.
