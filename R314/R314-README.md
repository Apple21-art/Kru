# Kru R314 native arrays and Adler-32

Extract on Linux x86-64 with executable modes and symbolic links preserved. Choose fresh output paths.

```sh
./kru cfg-native tests/r314/stage4_arrays.kru array-demo
./array-demo
./kru cfg-native tests/r314/arrays.kru stack-demo --stack-only
./kru build --speed tests/r314/adler.kru checksum-demo
sh tools/development/rebuild_r314.sh
sh tools/development/run_r314_checks.sh --full
```

All three examples exit with status 19. The full gate also requires qemu-x86_64 on PATH or KRU_QEMU_X86_64 pointing to it. The quick gate runs on the host.

## Fixed arrays

The wide assembly frontend accepts single-dimensional arrays of 1 through 16 i32, u32, i64 or u64 elements. Existing scalar aliases such as bool retain their native integer representation. An explicit type sets element width and zero-fills an omitted tail. An inferred literal takes its shape from the elements and must have at least one. Length or element mismatches reject. Nested arrays, array returns, slices, references, external array ABI and aggregate elements remain open.

```kru
fn add_at(values:[i32;4], index:i32)->i32 {
    var local := values
    local[index] += 7
    ret local[index]
}
fn main()->i32 {
    ret add_at([0,0,12],2)
}
```

Locals and parameters have value semantics. Function arguments can be identifiers or contextual literals. The internal calling convention has 16 flattened scalar slots across an entire argument list. Accesses support .len, literal subscripts and runtime i32 expressions. Negative runtime indices and indices at or above the array length emit a diagnostic on standard error and exit 101. A bare decimal subscript outside the shape rejects at compile time. Assignment evaluates the index once and checks it before evaluating the right-hand side.

The strict direct backend and wide-native both accept canonical IR32 INDEX (opcode 112). The record has an i32 destination, a defined i32 source, zero second operand, and an immediate limit from 1 to 16. It returns the index on success and can trap even when its result is unused. Each strict function and each mature executable shares its own cold diagnostic. Constant indexing resolves directly to a typed register. The strict emitter also elides a runtime guard if the checked SSA input is a known in-range constant or a value ANDed with a constant mask strictly below the array length. Runtime element selection currently emits a sequence of comparisons proportional to the array length.

Line breaks can terminate statements in this frontend. A newline in a skipped comment also counts. Same-line statements still require separators, and the semicolon inside an array type is mandatory. The compact frontend has its own grammar. Use cfg-native or wide-native for the new array features. Unified-build can select an available native path and reports a wide fallback when used.

## Adler-32

Import std::bytes::adler32 from the standard library through the ordinary build command. Start with 1 and call update_byte(previous, octet) for each byte. The low eight bits of octet are used. To concatenate independently calculated checksums call combine(left, right, right_length) with the exact unsigned 64-bit length of the right chunk.

## Bootstrap status

tests/r314/stage4_arrays.kru contains ten unmodified historical function definitions and a new checking entry point. Full stage4 and stage5 still reject. The experimental backend, bootstrap and compiler retirement gates remain open.

The repaired `./kru native-bootstrap` command checks the historical R0/R1/R2 seed chain and reconstructs the installed driver. A writable cache is required.
