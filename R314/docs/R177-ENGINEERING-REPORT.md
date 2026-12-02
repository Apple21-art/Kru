# Kru R177 — physical-register and spill-transfer verification

**Date:** 12 November 2026  
**Status:** tested, **development-only** native-output verification  
**Production baseline:** byte-identical R175 compiler, carried through R176

## Scope

R176 introduced an independent *virtual* Machine IR interpreter with CFG,
definite-assignment, and call-staging checks. That alone cannot say whether a
lowered program's **physical** register moves, stack-slot loads, saved-register
restoration, or ABI call setup are correct. R177 adds a bounded, independently
implemented physical-execution model of **actual x86-64 ELF bytes**.

This is **not** a full machine-code proof, not a native debug-info format, and
not an expansion of the source language. It does not remove the 254-register or
511-record limit. It does give the wider-register migration a concrete
three-way regression gate before the old byte-sized representation is changed.

## Implementation

`tools/development/verify_physical177.py`:

- Inspects ELF64 program headers directly, locates the executable `PT_LOAD`,
  and decodes Kru's **sectionless** generated executable with development-only
  GNU `objdump` in raw-binary mode. A second decode starts at the entry
  prelude's call target to avoid interpreting Kru's embedded trap text as code.
- Executes the supported scalar x86-64 subset in a **separate Python model**:
  64/32/16/8-bit register aliases and their zero-extension semantics;
  moves, sign/zero extension, LEA, integer arithmetic, bitwise operations,
  comparisons, selected shifts, pushes/pops, stack frames, branches,
  nested calls, and simple direct `syscall` exits.
- Tracks stack bytes independently, poisoning newly reserved or released
  stack ranges, and rejects reads from unwritten stack/spill locations.
- Checks every modeled `CALL` for SysV stack alignment, and checks every
  modeled `RET` for stack balance and restoration of RBX, RBP and R12–R15.
- Models Kru's intentional integer trap as a write to stderr followed by
  exit 101, including its actual message bytes.
- Rejects unsupported instructions/operand forms, external calls, unexpected
  syscalls, invalid ELF bounds, and programs exceeding an instruction budget.
- Optionally creates bounded JSONL **per-instruction transfer traces**:
  physical register changes, stack reads/writes, executed addresses,
  and control flow. Tracing is disabled by default and adds no overhead to
  the production native compiler.

This interpreter **does not** run inside `./kru`. Development requires Python
and GNU binutils. The shipped compiler still uses first-party pinned native
stages with no runtime Python, C compiler, LLVM or host assembler invocation.

## Tests and evidence

`tests/r177/physical_transfers.py` independently constructs Machine packets,
interprets their virtual values with the separate R176 oracle, emits native
ELFs through the unchanged production Machine backend, executes the ELF in a
real Linux process, and finally symbolically executes the physical locations.
Every accepted test must produce the **same expected exit status** in all
three models. This is compared at an observable boundary, not merely against
another compiler pass's internal expected code bytes.

| Gate | Measured result |
|---|---:|
| Generated Machine programs accepted | **267** |
| Virtual Machine oracle comparisons | **267** |
| Independent physical ELF comparisons | **267** |
| Native Linux process comparisons | **267** |
| Peak virtual-live pressure exercised | **220** |
| Largest observed modeled stack reads/writes per test | **52 / 53** |
| Nested call depth observed | **3** |
| Kru source range-loop fixtures | **24** |
| Source physical/native comparisons on `build` and `fast-build` | **48 / 48** |
| Runtime trap programs (divide by zero, signed overflow, shift) | **3**, each on both paths |
| Source runtime trap physical comparisons | **6** |
| Deliberate corruptions detected or distinguished from reference | **6 / 6** |

Deliberate corruptions cover: a spill reload from an unwritten stack offset;
a callee-saved register restored to the wrong destination; a missing stack
alignment adjustment; wrong outgoing stack cleanup; the inversion of a native
branch instruction (which changes the result but remains executable); and a
truncated ELF image. Each corruption is a **byte-level mutation** of an actual
emitted executable, never an invented virtual trace.

The R177 fixtures also exercise 16-argument calls, different live-pressure
profiles, control-flow diamonds/joins, loops, and signed/unsigned 64-bit
integer arithmetic. The runtime-trap cases verify stderr text as well as
exit 101.

Additional inherited checks run against the unchanged production compiler:

- R175: **2,560** scalar, typed SSA replay, and wide-integer checks passed.
- R174: **965** optimizer checks passed.
- R173: **86** range-loop checks passed.
- R176: **790** Machine programs, 1,580 oracle/native observations and five
  independent malformed-program mutations passed; **88** source-differential
  cases across four build paths passed.
- R169: **18/18** semantic diagnostic checks passed.
- R161: **28** backend-capacity tests passed against `--released` stage images.
- `./kru native-bootstrap` passed.
- All **five** independent compiler stage ledgers rebuilt to pinned identical
  ELF files via the development-only assembler and linker.

A first attempt to run the R161 capacity test without its `--released` option
failed because its unbuilt default `build/r161-backend` directory did not
exist. This was a **test setup failure**, not a compiler failure. The test
was rerun using the distributed, pinned production stages and all 28 tests
passed. The full historical suite was not run.

Raw outcomes: `docs/evidence/r177/physical-transfers.json` and
`docs/evidence/r177/source-physical.json`.

## Reproduction

From the extracted Working Kit root:

```sh
python3 tests/r177/physical_transfers.py
python3 tests/r177/source_physical.py
python3 tools/development/verify_physical177.py /path/to/kru-generated.elf
python3 tools/development/verify_physical177.py /path/to/kru-generated.elf \
    --trace-file /tmp/kru-register-transfers.jsonl --trace-max 4096
python3 tests/r161/backend_capacity.py --released
./kru verify
./kru native-bootstrap
python3 tools/development/rebuild_stages.py
```

JSONL tracing is opt-in and capped; a `trace_truncated` indicator makes the
truncation explicit. The verifier counts instructions separately from trace
retention. The timing of these Python/binutils checks is **not** a compiler
build-time measurement, and no runtime performance claim follows from them.

## What is and is not verified

This is a **sampled execution checker**: it follows the executed x86 path
through the modeled register and stack locations and compares its observable
result with a separate virtual oracle. It can detect meaningful spill, copy,
clobber, alignment, or branch errors on those paths. It does **not** prove that
all values in all blocks of every function agree, or that all unobserved dead
transfers are correct. Both the x86 decoder and the Python semantics are
independent implementation components but still have possible bugs.

Only the explicitly implemented scalar instruction subset is supported.
SSE2/XMM arithmetic, full signed/unsigned division execution, vector memory,
SysV aggregate classes, dynamic imports, scaled-index addresses, self-modifying
code, and general external syscalls are not verified by this tool. On an
unrecognized *executed* instruction, the gate fails rather than assuming it
has no effect. It is therefore **not** a replacement for real hardware testing,
ASan/UBSan, fuzzing, or the native allocator's own interference checker.

Production CLI, standalone SSA/Machine stages, fused compiler, runtime packs,
bytecode wires, public APIs, native pins, and generated-code selection remain
**unchanged from R176/R175**. This is a development verification expansion
with **zero bytes of ordinary executable growth** and **zero ordinary build
latency overhead**. No claim is made about improving program runtime speed.

## Next architectural step

1. Introduce versioned typed value IDs wider than one byte at the HIR/SSA and
   Machine interface, **not** by raising a constant inside the old byte wire.
2. Translate a bounded, separately verified subset to the existing backend
   until the new allocator supports wide identities, testing joins, loops,
   outgoing arguments, and result pair classes in both encodings.
3. Use a CFG-specific transfer trace to establish virtual-to-physical value
   identity at each edge and call boundary, then extend into spill-slot
   splitting and register coalescing.
4. Add source memory/effect/provenance semantics and observable I/O before
   allowing global speculative motion or dead-store elimination. Add general
   aggregate ABI, native floating types and line/debug information in versioned
   increments with explicit cost tests.

**Release integrity:** the local SHA-256 manifest and compiler image pins are
not signed by an external publisher. They check internal consistency only.
