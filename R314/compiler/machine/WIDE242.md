# R242 — Versioned IR32 interchange and native frontend arenas

## Scope and state

R242 implements **versioned, fully specified 32-bit field widths on the Machine
IR transport boundary**, a native serializer and checked import/narrowing path,
and mapped source compiler staging tables. It does NOT widen the internal
`KRMAC178` code generator, the SSA graph's auxiliary tables, or source-language
virtual-register IDs. **Programs needing more than 16,383 records in one
function still cannot compile.** A 32-bit wire representation is the first
migration stage, not evidence of unbounded lowering.

All production implementation is freestanding GNU x86-64 assembly and Linux
syscalls. Testing and packaging scripts use host tools only during development.

## Binary format: `KRMIR242` + `KRMTYP42`

All multi-byte integers are little-endian. No implicit alignment or padding.

| Field | Size | Description |
|---|---:|---|
| `KRMIR242` | 8 B | Exact format discriminator |
| `function_count` | u32 | At least 1 |
| `record_count` | u32 | At least 1 |
| function directory | `F*16` B | Each `{u32 first_record, u32 record_count, u32 argc, u32 reserved_zero}` |
| machine records | `N*20` B | Each `{u8 opcode, u8 lexical_depth, u16 reserved_zero, u32 dst, u32 a, u32 b, u32 immediate}` |
| `KRMTYP42` | 8 B | Typed trailer discriminator |
| type `function_count` | u32 | Must equal header F |
| type `record_count` | u32 | Must equal header N |
| type entries | variable | Each `u8 return_tag; u8 param_tags[16]; u32 value_count; u8 value_tags[value_count]; u8 zero_sentinel` |
| `KRMSTR87` | optional | Existing trailer (`8-byte magic; u32 byte_count; bytes[byte_count]`) |

Function record ranges must be contiguous, nonempty, and exactly cover N.
Entry function zero has at most one parameter; other functions have at most
16. Unknown opcodes, invalid types, uninitialized reads, malformed CFGs,
return shape errors and invalid cross-function calls are rejected by the
existing verified compiler **after** IR32 import and safe narrowing.

### Checked import

`KRMIR242` is recognized as an input format to the direct native compiler and
public `kru wide-build`. The importer validates packet lengths, directory
continuity, reserved bytes, register/type counts and the exact string trailer.
It then converts to canonical `KRMAC178`/`KRMTYP78` in a temporary buffer and
passes it to all inherited typed and CFG correctness checks. Nonrepresentable
values **fail closed**. In particular, 32-bit record and register IDs greater
than 65,535, more than 65,535 total records, more than 16,383 records per
function, and out-of-profile resource use cannot be lowered in R242.

The import translation uses the already read compiler input buffer plus the
normal output workspace. It does not use a Python script, library runtime,
C compiler, LLVM, or JIT.

### Native CLI

```sh
./kru emit-ir32 program.kru program.krir32
./kru wide-build program.krir32 program.elf
./program.elf
```

For direct native use:

```sh
./kru-wide180 program.kru program.krir32 --emit-ir32
./kru-wide180 program.krir32 program.elf --resource-report
```

Re-emitting imported IR32 is canonical (tested byte-for-byte). R242's exporter
uses the same proven pre-SSA source path as the legacy `emit-ir` command, so
it does not promise parity with the more advanced default `--ssa-cfg` source
path for every source file. Optimized output is compared to the equivalent
legacy *packet replay*, not mistakenly to all source optimizations.

## Source staging memory

Three frontend workspaces formerly in `.bss` are independently mapped in the
native compiler by the Linux `mmap` syscall:

- `ws185_functions`: `KRU_MAX_FUNCTIONS * 32` virtual bytes, RW anonymous;
  touched pages acquire backing when needed.
- `ws185_args`: `KRU_MAX_FUNCTIONS * 256` virtual bytes, RW anonymous, also
  physical-on-demand.
- `ws_records`: 192 KiB virtual reservation with `PROT_NONE` and `mprotect`
  commit in 64 KiB increments as records are emitted. The maximum source
  staging record count **remains 16,383**, pending IR consumer migration.

The pointer-based frontend arrays are used by the parser, source resource
reporting, debug-name capture, owned-return CFG checks and ownership lowering.
No arena bytes are copied into generated ELF files. The `--resource-report`
line exposes committed record bytes and separately states virtual reservation
for symbols/arguments. None of these numbers is measured RSS.

A residual hard limit now names the source function and its per-function
record usage before failing; no incomplete output executable is published.

## Evidence and limitations

`tests/r242/test_ir32_arenas.py` covers IR32 export/import, canonicalization,
byte-for-byte packet-vs-legacy replay, 501 functions, 5,300 assignments,
strings, branches, malformed inputs, and nonpublishing error paths. The
inherited R238-R241 scaling tests and R236-R237 vectorization tests remain
in the kit. See `Kru-R242-Engineering-Report.md` for measured results.

**Remaining redesign**: 32-bit ids throughout HIR/SSA, PHI edges, Machine IR,
register allocation, CFG worklists, relocation/debug tables and encoder;
versioned typed HIR/SSA output, truly growable record/source symbol arenas
without 16-bit ceilings, and end-to-end large-function execution. ARM64,
FMV, typed SLP, GPU and self-hosting were not implemented in R242.
