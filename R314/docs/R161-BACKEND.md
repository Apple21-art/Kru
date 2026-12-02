# R161 native backend capacity

R161 removes the old global 511-record Machine IR composition limit while
retaining the existing function-local allocator. The native backend accepts the
new typed `KRMAC161` wire, emits every function into one executable, and resolves
calls against global function positions. Normal compilation remains first-party
x86-64 assembly and Linux syscalls; Python and binutils below are development
verification tools.

## Wire and validation

`KRMAC161` has the same directory, eight-byte records, and `KRMTYP62` sidecar as
`KRMACH62`. It permits 1–256 functions and 1–65,535 global records, with at most
511 records in each function. Directory starts/counts remain u16; call identities
remain u8. Functions partition the records contiguously, branches must stay in
their owning function, and every function ends in its declared return form.

The original `KRMACH31`, `KRMACH60`, and `KRMACH62` contracts retain their
64-function, 511-global-record, 511-relocation, and 16 KiB generated-image bounds.
The larger input read buffer does not authorize larger legacy counts. Operand,
type, staged-argument, definite-assignment, reachability, and allocator validation
still runs before publishing any ELF bytes. A malformed final body therefore
cannot publish an earlier valid body.

The input packet is bounded by 1 MiB. The maximum new typed wire occupies
596,504 bytes, so this includes the entire directory, record array, 273-byte
per-function type witnesses, and second-return tags.

## Checked linear storage

Large programs allocate two anonymous read/write mappings with checked
`mmap(9)`. Allocation errors return compiler status 2 without stdout output.
Legacy programs retain the existing static tables and output buffer.

For actual record count `N` and function count `F`, relocation capacity is
`P = 2*N + F + 16`. Checked signed division can require two panic relocations
for one record. Every relocation writer checks the selected capacity.

| Global storage | Bytes |
| --- | ---: |
| Instruction positions | `4*N` |
| Branch-target and reachable flags | `2*N` |
| Definite-assignment input vectors | `32*N` |
| Liveness input/output vectors | `64*N` |
| Relocation positions/targets/kinds | `9*P` |
| Function positions and return kinds | `5*F` |
| Total, rounded to 16 bytes | `align16(102*N + 9*P + 5*F)` |

The maximum table mapping is 7,867,936 bytes. This is linear storage: each
liveness/definition vector has a fixed 256-bit virtual-register domain. The
256-vreg interference graph, colors, spill maps, constant analysis, and other
allocator scratch remain reused per function. There is no global N-by-N graph.

The output mapping reserves `256*N + 512*F + 1024` bytes, at most 16,909,056
bytes. Existing emission guards reserve up to 256 bytes per instruction and
512 bytes per function; the additional 1024 covers the fixed header, process
entry, and panic stub. Construction checks and the final size check use the
selected capacity. Global instruction and function positions remain available
until all branch, call, and panic fixups have resolved.

The 512-iteration analysis guards remain sufficient because each independent
function CFG has at most 511 records, branches cannot leave it, and its final
instruction is a return. Mappings remain live until compiler-process exit.
Only `mmap(9)` is added to the fused stage syscall interface; no `munmap`,
`mremap`, or `madvise` operation is required.

## Object and linker profile

| Boundary | Limit |
| --- | ---: |
| Object writer input ELF | 33,554,368 bytes, or 32 MiB minus 64 bytes |
| Serialized ET_REL object / linker object input | 33,554,432 bytes, or 32 MiB |
| Objects in one link packet | 8 |
| Complete link packet | 268,435,504 bytes |
| Initialized linked ELF image | 67,108,864 bytes, or 64 MiB |
| Linked memory including zero-fill BSS | 134,217,728 bytes, or 128 MiB |

The object writer's 64-byte input margin covers its serializer overhead, so
every accepted maximum-size compiler image fits the object and linker profile.
The linker packet limit includes its 16-byte header, eight four-byte lengths,
and eight maximum-size objects. The read buffers include an extra sentinel
span to reject oversized input while accepting the exact published boundary.
Existing checked section ranges, alignment, relocation extents, arithmetic,
symbol provenance, and final output publication remain in force.

Object/link byte buffers use demand-paged BSS: approximately 64 MiB of virtual
address space for the writer and 320 MiB for the linker, plus small metadata.
Only actual input/output pages are touched. These are explicit resource costs,
not a claim that R161 reduces RAM. The CLI's object-size guard must agree with
the 33,554,432-byte linker object bound.

## Verification evidence

The first 16-case test set was run against immutable verified R160 before
implementation: seven expected failures exposed the missing new wire and the
old downstream code-size barrier. The completed 28-case set has 15 expected
failures against verified R160 and passes all 28 against the released R161
stages. Reports are `evidence/r161/backend_baseline.json`,
`backend_baseline_qualification.json`, and `backend_released.json`.

Coverage includes exact 65,535 global records, 511/512 local-record acceptance
and rejection, 256 functions, staged calls and recursion at callee 255, a
256-function tail chain, branch targets beyond global index 64,000, binary64
bit arithmetic with SSE pair returns at callee 255, and two panic fixups per
checked division. Native execution verifies the resulting arithmetic values.
Late invalid bodies, undefined uses, bad types/signatures, cross-function
branches, malformed lengths/directories, and allocation failure publish no
output. Generated ELF, object, and linked images larger than 16 KiB execute.

Downstream tests accept exact 32 MiB objects, eight objects, 64 MiB initialized
images, and 128 MiB memory images. The respective oversized/count violations,
PC64 relocation extent faults, and a malformed final object fail atomically.
Small generated code matches R160; small object/link output is byte-identical
across the development and released stage builds.

Additional maintained validation passed against the candidate Machine stage:
`tests/mach37/run.sh` including 48 source executions; R124's 60 scalar-width and
200 spill/full-width cases with immutable R160 byte comparisons; and R131's
24 SSE/SSE ABI cases with malformed-wire checks. The integrator owns the complete
source/SSA/fused release qualification and its fresh independent review.

## Measured costs

`evidence/r161/backend_measurements.json` records five samples per case, actual
mapping sizes, generated bytes, native peak RSS, and immutable baseline/candidate
stage hashes. A tiny development-only native fork/exec/wait4 launcher avoids
counting Python's resident fixture data as native compiler RSS. Elapsed time
includes the launcher and process creation. Very short static processes can
report zero KiB at the kernel's sampling granularity; that is not zero memory.

| Fixture | Records | Functions | Generated ELF | Median elapsed | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sparse constants | 512 | 2 | 616 B | 0.951 ms | Below sampling granularity |
| Sparse constants | 4,096 | 9 | 696 B | 4.162 ms | 256 KiB |
| Sparse constants | 16,384 | 33 | 960 B | 13.620 ms | 1,024 KiB |
| Sparse constants | 65,535 | 129 | 2,016 B | 56.076 ms | 3,968 KiB |
| Dense division guards | 1,024 | 3 | 34,279 B | 1.717 ms | 128 KiB |
| Dense division guards | 32,195 | 64 | 1,061,336 B | 28.747 ms | 4,864 KiB |
| Dense division guards | 64,899 | 128 | 2,138,904 B | 55.955 ms | 9,728 KiB |

Sparse fixtures remove dead constants; dense fixtures retain observable checked
divisions and both panic branches. These observations describe this environment
and do not establish a speed or memory improvement. Existing small-program
timings remain dominated by process-launch noise.

## Replay and byte reproduction

For development candidates, using binutils only to originate test images:

```sh
bash tests/r161/backend_build.sh
python3 tests/r161/backend_capacity.py --directory build/r161-backend --report evidence/r161/backend_candidate.json
python3 tests/r161/backend_measure.py --previous /path/to/verified-R160/compiler/prebuilt/kru-machine37.elf
```

For a clean released archive, no development candidates or assembler are needed
to run the capacity oracle; Python only constructs/checks test fixtures:

```sh
python3 tests/r161/backend_capacity.py --released --report evidence/r161/backend_released.json
```

`--directory PATH` accepts either `machine37.elf` or `kru-machine37.elf` filename
prefixes, likewise for object/link stages. `--baseline --directory PATH` runs the
same oracle against a verified old tree; its 15 failures are expected evidence
of absent R161 features, and its process status is 1.

The development build script strips object/link candidates and links them as
PIE. Published object/link stages retain their historical linker modes and
object basenames. Their executable bytes therefore differ while their emitted
objects/images agree. The candidate Machine stage already uses the published
Machine linker flags. Published stage sizes are 37,584 bytes for Machine,
13,864 for object, and 13,752 for linker; development object/link candidates are
13,008 bytes each.

These exact commands reproduced all three published backend stage bytes:

```sh
mkdir -p build/r161-backend/reproduce
as --64 -o build/r161-backend/reproduce/machine37_r40.o compiler/machine/machine37.S
ld -s -pie --no-dynamic-linker --build-id=none --hash-style=gnu -o build/r161-backend/reproduce/machine37.elf build/r161-backend/reproduce/machine37_r40.o
as --64 -o build/r161-backend/reproduce/object34.o compiler/object/elf-object34.S
ld -shared -e _start --build-id=none --hash-style=gnu -o build/r161-backend/reproduce/elf-object34.elf build/r161-backend/reproduce/object34.o
as --64 -o build/r161-backend/reproduce/link37.o compiler/link/elf-link37.S
ld -o build/r161-backend/reproduce/elf-link37.elf build/r161-backend/reproduce/link37.o
cmp build/r161-backend/reproduce/machine37.elf compiler/prebuilt/kru-machine37.elf
cmp build/r161-backend/reproduce/elf-object34.elf compiler/prebuilt/kru-elf-object34.elf
cmp build/r161-backend/reproduce/elf-link37.elf compiler/prebuilt/kru-elf-link37.elf
```

The object basenames `machine37_r40.o`, `object34.o`, and `link37.o` are intentional.
The all-five-stage check is `python3 tools/development/rebuild_stages.py`.

| Published stage | SHA-256 |
| --- | --- |
| Machine | `3b1436fddd25b53858c531f2dbd665a6d8369e165ba2e8e018db60c07876dfd2` |
| Object | `9386147d56e015a8bbbdd2d04df3e4e811e3b488064ebbd58615001c091e921a` |
| Linker | `a89f069ba504e7c1fb7dde0927c284be5970b8cb0e1a1f38da2353bf5cac4add` |
