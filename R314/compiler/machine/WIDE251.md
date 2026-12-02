# R251 — Wide-native feature migration (bounded, opt-in)

The Linux x86-64 assembly compiler now directly lowers additional typed SSA/IR32
operations. These operations are **not** translated through a hidden legacy
build path. The published `kru build` remains the preserved mature compiler.

## New native lowering

- `sqrt64(f64)` uses baseline x86-64 SSE2 `sqrtsd`; f64 type and destination
  register tags are checked before writing any executable.
- `puts` writes checked in-ELF string bytes; the optional `KRMSTR87` trailer is
  strictly bounded and validated. `putc` uses a checked 0–255 byte argument.
  `getc` reads one byte from stdin, matching the tested ordinary-build behavior.
- `buf`, `get`, `set`, `buflen`, `subbuf` and owned `release` use checked handle
  descriptors emitted by the new backend. Linux `mmap` backs payloads and
  bounded 4096-byte metadata slabs. A view is zero-copy; nested views carry
  the ultimate owner descriptor. An owner release revokes its views. Handle
  arithmetic, invalid bounds, out-of-range values, double-free and revoked
  accesses trap with exit status 101. Descriptors are not recycled while
  stale references may still exist.
- Signed i32/i64 `div` and `rem` check zero and MIN/-1 overflow before
  `idiv`; the generated code traps rather than raising an unhandled SIGFPE.
- Existing CFG definite-assignment checks include newly recognized defining
  operations. Bare IR32 packets cannot forge valid buffer handles with a
  constant instruction.

The implementation uses a reloc-free native code snippet module
`wide251_buffer_snippets.S` included at assembler level from `wide179.S`,
with validated code copying and branch/literal relocation in
`wide246_native_ir32.S`. No C, Python runtime, JIT daemon or LLVM is needed
for the compiler or emitted executables. Python is used only to drive tests,
retirement audits, performance measurement and release packaging.

## Entrypoints

```sh
sh tools/development/rebuild_r251.sh
./kru version
./kru build project.kru project.elf            # preserved mature backend
./kru ssa-wide-native project.kru wide.elf     # new SSA/IR32 native path
python3 tests/r251/test_feature_migration.py
python3 tools/development/r251_retirement_gate.py  # exits 1 intentionally
```

## Validation scope

`tests/r251/test_feature_migration.py` reports 285 supported source-level
comparisons against ordinary build, 18 intentional runtime error/trap tests,
and 78 rejected malicious IR32 packets. It runs a wider set of trailer fuzz
probes; its displayed totals count rejected probes, not the number attempted.
Tests compare exit status, stdout, stderr, and replay the typed emitted IR32
in a separate native backend invocation. Tests cover metadata slab rollover,
view aliasing, nested view access, use-after-release and signed division.

Inherited test results confirmed after migration:

- R250 CFG / wide 155 groups
- R249 SSA source bridge 67 groups
- R248 recursive / float 144 groups
- R247 multi-function 348 groups
- R246 wide native boundary and arithmetic suites passed
- R242 IR32 arena/import/export suite passed
- R243 19 large-record suite groups passed
- R244 43 wide CFG groups plus 16 allocator parity pairs passed

These are regression results **not** complete *wide-only* language parity.
In particular, some inherited suites exercise the mature compiler.

## Retirement decision: BLOCKED

The new R251 audit passes 13 sampled feature cases but still **rejects an
ordinary supported integer left shift**. It also lacks independent complete
wide-only proof for aggregate/FFI ABI, every buffer API and ownership transfer,
general spilling, float/IEEE corner cases, debugger parity, broad optimization,
CPU multiversioning/QEMU execution and native bootstrap. The current source
SSA emitter still has older narrow staging restrictions. Therefore the gate
always exits nonzero; do not retire the mature compiler, modify its
`kru build` dispatch, or imply v1 completion.

## Portability and memory

This is Linux x86-64 only. `sqrt64` uses universally present x86-64 SSE2;
integer code relies on scalar baseline instructions and Linux syscalls.
Neither ARM, Windows, macOS nor emulated ancient CPUs were validated.
Metadata memory for buffers is allocated in bounded slabs as needed rather
than reserved for every source program. A full peak resident-memory audit is
not part of this release; no unmeasured RAM promises are made.

See `Kru-R251-Engineering-Report.md` and `benchmarks/r251/timings.json`.
