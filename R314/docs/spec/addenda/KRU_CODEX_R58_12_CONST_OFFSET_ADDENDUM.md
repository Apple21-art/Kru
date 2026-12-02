# Kru Revised 6 — Proposed R58.12 Addendum: Field Offsets and Scalar Constants

**Scope:** R58.12 is a partial implementation of compile-time metaprogramming and static layouts; this addendum documents its accepted subset and an added `offset_of` reflection form. It does **not** replace the Revised 6 Codex.

## Grammar (implemented bounded subset)

```ebnf
GlobalConst     ::= ["pub"] "const" Identifier ":" NativeScalar ":="
                    "comptime" "{" UnsignedConstExpr "}" [";"] ;
NativeScalar    ::= "i32" | "u32" | "i64" | "u64" ;
FieldOffset     ::= "offset_of" "<" KnownStruct ">" "(" (FieldName | Index) ")" ;
LayoutIntrinsic ::= "size_of" "<" SizedType ">" "(" ")"
                  | "align_of" "<" SizedType ">" "(" ")"
                  | FieldOffset ;
```

The preceding scalar `comptime` evaluator supports bounded pure unsigned arithmetic, shifts, bitwise operations, parenthesized expressions, previous constants, and verified layout intrinsics. No user-defined comptime functions or effects are implied.

### Static guarantees

- `offset_of<T>(field)` returns the exact naturally aligned declaration-order byte offset in the current Linux x86-64 layout model. Queries never reorder fields, and undefined or invalid fields fail compilation.
- Every top-level constant has an explicit source scalar type and a compiler-validated representable value. It is immutable and inlined when referenced. No untyped implicit conversion is introduced.
- Overflow, unknown names, invalid signatures and over-capacity conditions reject without replacing the existing output executable.
- No runtime aggregate semantics, pointer safety, provenance model, memory SSA, floating-point arithmetic or generalized Codex conformance is claimed by these compile-time facilities.

### Capacity

Up to 64 named struct types, 64 fields per struct, 64 top-level constants, 32 source functions and 511 HIR records; all existing nested-layout depth and integer bounds remain. Generalizing these capacities requires the larger versioned typed-IR redesign.
