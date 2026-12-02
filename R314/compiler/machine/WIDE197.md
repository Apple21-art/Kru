# Kru R197 — Native typed-Machine basic-block CSE

**Target:** Linux x86-64 baseline, freestanding assembly compiler, native ELF output.

The R197 pass runs between `wide182_optimize` and `wide182_prune`, after raw typed-Machine verification, inside `kru-wide180`. It uses a direct-mapped 4096-entry expression cache and 16-bit virtual register IDs, not stack locations or hardware register positions. This is a step toward generalized source-independent optimization, **not** global value numbering or unified SSA.

## Semantic safety

- Expressions are reused only for a whitelist of total integer arithmetic, bitwise, rotation and comparison opcodes. Division, checked shifts, pointer/buffer operations, syscalls and f64 operations are deliberately excluded.
- Key: exact operation, canonicalized operand ID order *only for commutative operations*, and last-definition record versions of both inputs. The cached result must also retain its last-definition version.
- Epoch is advanced on any branch target entry, unconditional/conditional jump, return, function call, and each new function. Results are never reused from a different control-flow predecessor.
- Input remains typed and verified before CSE. On a match, the original IR record becomes a typed `COPY` (opcode 11). R182 dead-value pruning subsequently handles unused values.
- Direct-map collisions miss safely. No speculative hoisting, pointer analysis or interprocedural assumptions are made. Runtime trapping instructions remain untouched.
- Native assembly only; compilation does not invoke Python, C, LLVM or a host assembler/linker.

## Rebuild and tests

```
sh tools/development/rebuild_r197_native.sh
KRU_R196_REF=/path/to/unmodified/R196/kru-wide180 sh tests/r197/native_block_cse.sh
```

The suite uses deterministic generated code with changed operands, repeated expressions, commutativity, mutable variables, loops, branches, recursive functions, I/O and checked exceptions. Program stdout/exit codes are compared against the unmodified R196 compiler when `KRU_R196_REF` is supplied.

## Explicit limitations

The pass is **local**, one-pass, forward-scanned, and does not perform full alias analysis, value numbering across joins, phi lowering, generalized scalar replacement, complete ownership, spill insertion, aggregate ABIs, or CPU multiversioning. It does not claim global runtime speedups. QEMU cross-generation testing is not certified here.
