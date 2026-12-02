# Kru R162 demand-pack prototype report

9 November 2026. R161 is preserved; the user prioritized a selective, authenticated
math-pack prototype over the next source-math expansion. This delivers that
prototype, not a complete R162 language/math release.

## Measured target

Same source program, all 67 public real/exact operations and their assertions.
51 seeded-order trials per case on AMD EPYC 9V74, one pinned logical CPU; fresh
processes and warm filesystem/page cache. No privileged cold-storage eviction.
Source outputs are byte-identical to the canonical provider executable. Every
emitted executable is executed and must pass all 67 checks after the timed step.

| Path | Median | p95 |
| --- | ---: | ---: |
| R161 source build | 133.528 ms | 164.182 ms |
| Authenticated pack → executable file | 1.312 ms | 1.891 ms |
| Authenticated pack load + all-67 execution | 1.759 ms | 2.344 ms |
| One abs function, load + execute | 0.219 ms | 0.552 ms |
| isqrt dependency closure, load + execute | 0.226 ms | 0.293 ms |
| Already-trusted whole ELF copy | 1.304 ms | 1.778 ms |
| Already-trusted whole ELF execution | 0.765 ms | 1.007 ms |

The authenticated emit median is about 102 times lower than source compilation
for this workload. Its maximum sample was 5.228 ms; 2 ms is not a per-invocation
guarantee. Load-plus-execute p95 is 2.344 ms. Plain prebuilt controls are essential:
the major gain comes from reusing offline compiler work. The ordinary source
import path remains unchanged, and no numerical kernel itself became 102x faster.

A/A medians: source 133.528/130.869 ms; authenticated emit 1.312/1.345 ms. Raw
samples remain in benchmark.json. Inner native clock brackets measured median
0.959 ms for all-67 load/emit and 22.724 microseconds for abs load/run, excluding
process exec/exit and including instrumentation overhead. The final wall figures
use the uninstrumented runtime executable and include file creation, chmod and
atomic rename, alongside process startup and stdout writes.

The first timed harness used a POSIX subprocess timeout and reported 2.52 ms.
A rotated 41-pair A/B isolated about 1 ms of timed-wait polling overhead: 2.60 ms
with timeout versus 1.53 ms blocking wait for the same executable. The final
harness uses blocking waits for all paths; old results and the A/B are retained,
not silently dropped. Correctness/security tests still use timeouts. These are
single-host descriptive observations, not confidence-qualified cross-CPU wins.

## What is actually loaded

| Request | Functions loaded | Requested pack bytes | Emitted executable |
| --- | ---: | ---: | ---: |
| abs | 1/154 | 425 | 544 B |
| isqrt | 2/154 | 1,025 | 800 B |
| all67 | 154/154 | 102,045 | 47,984 B |

These are requested userspace pread ranges, not physical disk-sector traffic:
kernel pages and read-ahead may fetch more. A native developer syscall wrapper
logs real read requests and memory protections; all emitted bytes/results match
the ordinary loader. ptrace was blocked, so this is not a claimed strace result.
The complete test genuinely uses all 154 blocks; it does not gain an artificial
win by dropping any of the 67 calculations. Subset loads show the selective case.

The loader is 13,704 B; pack 103,136 B. Raw two-file runtime totals 116,840 B.
The indexed authenticated pack is larger than the original 46,775 B executable:
it carries directory entries, fixups and proof paths. This is a startup/selectivity
tradeoff, not a claim of universal compression. Compact all-67 output is 47,984 B;
proof metadata was removed from emission, reducing an earlier 93,728 B output.
The same arena reserves 94,208 virtual bytes; a subset touches only its selected
blocks/pages. Reservation is not an RSS claim, and no zero-memory claim is made.

## Implementation

The offline producer compiles real Kru source through its first-party stages,
instruments a developer copy of the Machine emitter to export exact function
positions and fixups, and checks its output against the released emitter bytes.
There is no disassembly guesswork or C/LLVM math implementation in the pack.

Blocks contain native function stencils and callee/panic rel32 fixups. Numeric ID
lookup directly addresses a 64-byte entry. The Merkle leaf commits to the ID,
entry, code and fixup bytes, with domain-separated internal hashes; the exact
header and root are embedded in the loader. Proof siblings travel with each
block, so loading a subset never needs the whole directory or tree. Cost depends
on reached blocks/edges/bytes and logarithmic proof paths, not simply O(K) in
all dimensions. No gzip/zstd decoder sits on this path.

Opened files must be regular, exact-size, nonsymlink final components; NONBLOCK
prevents FIFO hangs. pread copies bytes into a private anonymous RW arena before
hashing. Directory/proof/code/fixup bounds, tags, count and allocation arithmetic
are checked; the requested entry's static dependency closure is loaded with reserved addresses
for cycles. A conditional branch may reference a callee that these particular
inputs do not execute; this version is not a first-dynamic-call resolver. Code becomes
RX only after the whole closure validates. No RWX mapping, executable file-backed
mapping or file mutation after validation can change the private checked copy.
Emit performs three checked passes to reserve compact addresses, repatch rel32
slots while old metadata is intact, and forward-memmove code in allocation order.

Trust begins with the publisher-selected loader/root. Merkle validation is not
an authentication system if an attacker can replace that trust anchor. It does
not prove mathematical correctness or sandbox malicious publisher code. Semantic
failures emit no stdout; output-device errors can still interrupt a stream.

## Qualification

- Production runtime regression: 12/12 methods pass, including exact integer and
  full-width modular subsets, same all-67 program, compaction, selected/unused
  corruption, header/directory tampering, arity/overflow, symlink and FIFO cases.
- Independent review: Ready for the stated prototype scope. All 154 leaves and
  canonical function stencils reconstructed; all 130 eligible emitted root
  layouts, patches and padding checked byte-for-byte; 256 mutations rejected.
  Actual 1,000-call mutual recursion, count 256, depth/high ID 255 and a 60 KB
  overlapping compaction fixture pass. No blocking finding remained.
- Owner fixtures: 21 freshly pinned malformed catalog cases fail closed; executing
  recursion/sibling/tail/argc/overlap fixtures pass. These are counted separately
  from independently designed tests.
- Released stripped executable has identical allocated section bytes, virtual
  addresses and entry to the reviewed unstripped executable. Its own regression
  and native I/O/protection audit pass. Original reviewer hashes are retained.
- Native I/O audit observes only expected closure entries/blocks, one anonymous
  RW allocation and a final RX transition. Corrupt unused payload/index data is
  not read when selecting abs. Whole-file integrity is intentionally deferred
  until those functions are requested.
- Fresh path-with-spaces execution with PATH=/nonexistent passes direct and
  emitted all-67 execution. qemu64/core2duo/Haswell/EPYC emulated compatibility
  passes; this is not physical hardware performance qualification.

No existing compiler/math production code was modified. The earlier R161 120/22
suite results remain baseline history, not newly claimed R162 full-suite passes.
This independent prototype has its own tests; numerical implementations retain
the R160/R161 accuracy/domain contracts and are not claimed exhaustive here.
The minor review documentation mismatch was corrected; no production fix was
needed. Its resolution and exact code/image identities are retained.

## Reproduce and boundaries

Runtime: unzip the small Demand-Pack archive and follow README.md. Source replay:
apply the Source-and-Evidence overlay to verified R161, then:

```sh
python3 tools/development/build_pack162.py
python3 tools/development/build_loader162.py
python3 tests/pack162/test_pack.py
python3 tests/pack162/audit_io.py
python3 tests/pack162/benchmark.py --trials 51
```

Independent replay additionally needs the private metadata emitter created by
the producer and an unstripped build/pack162-loader/loader.elf built with as/ld;
the overlay README gives the exact command. Python/binutils are developer-only.
Default runtime needs only Linux x86-64, the pinned loader and its pack.

Scope: fixed catalog (maximum 256 blocks), block<=64 KiB, arena<=4 MiB, INTEGER
external scalar arguments up to six, scalar RAX output. Internal compiler ABI
calls are preserved. Ordinary new-source imports and automatic stable-name lookup
are not yet integrated. Current loader is first-party assembly; writing it in
Kru source awaits file/mapping primitives. The science-object linker and inverse/
complex-math expansion remain pending after this user-requested priority change.

No GMP/NumPy loading comparison or kernel victory is claimed. Native libraries
already benefit from operating-system demand paging; Python import time cannot
stand in for numerical kernel throughput. Copy/patch at function granularity
is related to published work, not a claim of inventing its instruction-stencil
compiler. This prototype does not implement a general untrusted IR execution VM.

Primary references: [Copy-and-Patch, Xu/Kjolstad](https://compilers.stanford.edu/publications/copy-and-patch/),
[Linux mmap](https://man7.org/linux/man-pages/man2/mmap.2.html),
[Python subprocess waits](https://docs.python.org/3/library/subprocess.html).
All timing and I/O claims above come from retained local executions, not those
references. Archive identities and fresh-extraction checks are separate records.
