# Kru Codex — R57 Concise Syntax Addendum

Status: **implemented for the bounded `i32` native source compiler**. This text is an explicit proposed amendment to the Revised 6 language grammar; it does not claim the rest of the Codex is implemented.

## Principle: recognizable short words, precise long names

A spelling should be short where its meaning remains immediately recognizable (`fn`, `ret`, `pub`, `let`, `var`, `use`). Names requiring precision, especially mathematical formats (`f8e4m3fn`, `BigFloat`, `Decimal128`), remain descriptive. `ret` is the only return keyword; no `return` alias is added.

## Chapter 5 amendment: statement boundaries

Outside strings and comments, a statement may end at (a) `;`, (b) a line break when the complete expression/statement has already ended, or (c) the immediately following `}` closing its block. The parser consumes a newline as a statement terminator **only after an otherwise complete statement**. When an operator still requires an operand, the expression continues across the newline. Two independent statements written on one line need `;` between them.

This rule supersedes the old blanket statement that all whitespace is semantically equivalent for **statement boundaries**. Whitespace inside expressions still separates tokens. A line comment terminates the statement at its newline.

Valid:

```kru
var n := 3
n *= 5
ret n
```

Also valid:

```kru
var n := 3; n *= 5; ret n;
```

Invalid:

```kru
var n := 3 n *= 5
```

## Chapter 11 implementation: compound assignments

The Codex's `OP=` family is implemented for single mutable `i32` local bindings. The compiler checks that the left binding is mutable, reads the prior value once, evaluates the right expression once, executes the corresponding checked/wrapping arithmetic, and commits the result once. The left operand cannot currently be a field, index, dereferenced pointer or borrowed place; those general cases require place-expression and memory-aware HIR.

## Chapters 5, 14: other supported syntax

`0x...`, `0b...`, `0o...` and `_` within integer digits are recognized with exact i32 range validation. `loop {}` accepts nearest-loop `break` and `continue`. Chained `else if` shares the native CFG parser and uses a bounded nesting depth of 16. These are implemented, not merely desired spellings.

## Unimplemented requirements

This amendment does not introduce typed numeric values beyond `i32`, true `bool`, arrays/slices, structural place expressions, user-defined aggregates, ownership/reference checking, generics, traits, `f16`/`f128`/`BigInt` source expressions, Kru-X, asynchronous execution, general linker/archive support, or self-hosting. Those remain normative Codex goals; native math kernel objects do not substitute for first-class syntax.
