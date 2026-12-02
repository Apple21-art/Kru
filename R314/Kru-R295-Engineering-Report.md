# Kru R295 — native CFG-aware register allocation

**Status: verified scalar backend milestone; full-language Kru v1 and legacy retirement remain blocked.**

R294 assigned every representative SSA value a stack home. R295 adds global
GPR allocation and real spilling to that same native SSA emitter, then reuses
spill slots and schedules PHI transfers between actual physical locations.
The new command remains strict: unsupported source fails instead of calling
another code generator. All implementation is first-party freestanding
x86-64 assembly; GCC/Python/shell are benchmark or development tools only.

## Actual implementation

- **CFG-aware liveness:** a backwards fixed point over dense representative
  SSA identities, including the correct PHI operand on each predecessor
  edge. Ordinary definitions and retained PHIs kill their own values;
  aliased PHIs remain live-through values.
- **Global linear-scan allocation:** conservative interval hulls include
  uses/definitions, block live-ins/live-outs and PHI entry definitions.
  Start-position buckets order intervals; eight GPRs are reused after
  expiration. Under pressure, farthest-ending intervals spill when that
  benefits the newly arriving interval. Locations apply to whole intervals
  before code emission; this is not interval splitting or a spill-cost model.
- **Real stack spills:** operands load and results store through their
  assigned stack locations. The zero-register `--stack-only` mode provides
  an independently executable differential reference through the same
  SSA/interval/physical-copy pipeline.
- **Spill-slot reuse:** release/start buckets share stack slots only when
  conservative lifetimes do not overlap. The algorithm avoids a quadratic
  interference matrix or stack-slot search.
- **Physical PHI scheduling:** identity moves disappear; source-use counts
  select safe destinations; cycles save one old destination and redirect
  its pending sources through a dedicated temporary slot. Register/stack
  mixtures and fan-out preserve simultaneous-copy semantics.
- **Audit export:** `emit-cfg-alloc` publishes nonexecutable `KREG295!` data
  containing resolved aliases, physical locations, spill homes and intervals.
  Canonical `KSSA294!` typed SSA export remains unchanged.
- **Native integration:** the pinned CLI/backend generation, strict option
  checks, anonymous-file no-overwrite publication and stop-ship source-loop
  execution gates include the new allocator and stack-only route.

RBX/RBP/R8/R9/R10/R13/R14/R15 hold persistent values. RAX/RCX are calculation
scratch and R12 is the stack base. The chosen bank survives the supported
Linux GETC/PUTC syscall sequences. **This does not establish call-aware SysV,
FFI or XMM allocation:** source calls remain outside this path.

## Same-run measured gains

Forty warm interleaved rounds per workload, with deterministic randomized
route order on an **AMD EPYC 9V74** host. This is not the user's Ryzen 9950X.
Each round compares current register codegen, current stack-only codegen,
the retained immutable R294 executable, mature wide-native codegen and GCC
-O2. Inputs and observable exit/stdout results match across all variants.
Loop/xorshift use 500,000 iterations; pressure uses 200,000 iterations with
12 input values carried through the hot loop.

| Workload | R294 runtime ms | R295 runtime ms | GCC -O2 runtime ms | R294/R295 speedup | ELF bytes, R294 → R295 | Stack bytes, R294 → R295 |
|---|---:|---:|---:|---:|---:|---:|
| branch | 0.301 | 0.307 | 0.277 | 0.98x | 594 → 462 | 176 → 16 |
| loop | 2.492 | 1.502 | 0.796 | 1.66x | 850 → 549 | 304 → 16 |
| xorshift | 2.680 | 1.650 | 1.215 | 1.62x | 1000 → 638 | 384 → 16 |
| pressure | 1.413 | 1.037 | 1.010 | 1.36x | 1397 → 1103 | 640 → 96 |

Tiny branch-only timings are dominated by process launch and scheduler
noise; there is no meaningful branch-only throughput win here. The two hot
loop workloads are about **1.62–1.66x faster than R294** in this run; the
pressure workload is about **1.36x faster**. GCC remains faster on the two
hot loops; pressure is close to GCC, without a claimed GCC win. These are
four workloads, not a general performance guarantee.

GCC's reference is freestanding C with inline Linux syscalls and `-O2`,
without libc, LLVM or `-march=native`. Its larger ELF files have a different
linker layout and do not imply poorer machine code. Exact source, inputs,
P95 values and tool/host versions are included in the benchmark script/JSON.

| Workload | Route | Full compile median ms | Runtime child CPU median ms |
|---|---|---:|---:|
| branch | r295_regs | 0.736 | 0.134 |
| branch | r295_stack | 0.690 | 0.136 |
| branch | r294_cfg | 0.695 | 0.129 |
| branch | mature_wide | 0.668 | 0.130 |
| branch | gcc_O2 | 21.739 | 0.135 |
| loop | r295_regs | 0.747 | 1.308 |
| loop | r295_stack | 0.756 | 1.825 |
| loop | r294_cfg | 0.711 | 2.248 |
| loop | mature_wide | 0.739 | 1.679 |
| loop | gcc_O2 | 23.341 | 0.651 |
| xorshift | r295_regs | 0.785 | 1.478 |
| xorshift | r295_stack | 0.729 | 2.240 |
| xorshift | r294_cfg | 0.724 | 2.497 |
| xorshift | mature_wide | 0.682 | 4.242 |
| xorshift | gcc_O2 | 23.082 | 1.045 |
| pressure | r295_regs | 0.789 | 0.872 |
| pressure | r295_stack | 0.772 | 1.177 |
| pressure | r294_cfg | 0.717 | 1.266 |
| pressure | mature_wide | 0.725 | 1.490 |
| pressure | gcc_O2 | 31.013 | 0.867 |

Compile timings include CLI startup, pin verification, backend compilation
and atomic publication; they exclude source-file creation and rebuilding
the compiler. Runtime wall time includes process launch. Child CPU time
separately records consumed work and kernel time, excluding the Python
parent's scheduling delay. A CPU-0-pinned trial was discarded after severe
startup/scheduling stalls; published results use normal affinity and
interleaved comparisons. No GMP, QBE or Goose performance claim is made.

## Memory and footprint

The frame is now `align16((spill_slot_count + 2) * 8)`, reserving byte-I/O
scratch and one cycle temporary. It no longer reserves a scratch slot for
every source vreg. Branch/loop/xorshift frames are **16 bytes**; pressure is
**96 bytes**, compared with **176/304/384/640 bytes** in R294.

For these fixtures, same-profile native backends stopped at a test-only
publication barrier showed **488–512 KiB peak RSS** and **46,832 KiB virtual
address space** for register codegen. These are backend-only `/proc` samples,
exclude the CLI and are slightly affected by instrumentation layout. The
new analysis consumes more compiler memory than R294's historical measured
440–452 KiB; smaller generated stack frames are not a compiler-RAM win.
GCC memory and cold-cache behavior were not measured.

The current CLI is **46,176 bytes**, the native backend is **156,368 bytes**,
and the seven selected native executables total **267,584 bytes**. The full
working kit also contains libraries, sources, tests and historical release
generations; that total is not its full installed tree size. Final archive
size, inventory and hashes are in the separate clean-extraction audit.

## Executed verification

| Evidence | Observed result |
|---|---|
| Independent physical allocation reports | **446 checked** |
| New allocation/alias/liveness/interference assertions | **434,244 passed** |
| Highest simultaneous liveness in pressure tests | **28 values**, with eight allocatable GPRs |
| Register assignments checked | 6,379 |
| Spilled intervals checked | 5,862 |
| Spill-slot reuse instances checked across reports | 2,865 |
| Stack-only executable comparisons | 211 |
| Retained R294 executable comparisons | 211 |
| New mutated IR32 corpus | 1,200: 1,158 rejected; 42 accepted and independently allocation-checked |
| Inherited R294 semantic/SSA/capacity/mutation suite | 48,277 assertions; 400 native executions; passed |
| Anonymous publication/abort/umask/24-writer tests | Passed |
| R293 integration/safety and stable build byte parity | 545 + 610 assertions passed |
| Historical R242–R271 production suites | 35/35 passed |
| R292/R291/R290/R289/R288, pair returns, wide ABI, SysV and DWARF gates | Passed |

The independent Python verifier derives aliases, PHI edge inputs, live sets,
register interference and spill-slot conflicts from canonical SSA rather
than trusting native live sets or intervals. It also reconstructs interval
bounds and rejects overlapping uses of a physical register or stack slot.
Execution compares manual/Python expectations, the new register path,
stack-only path, the actual retained R294 binary and mature wide-native
where applicable. Counts include repeated graph checks and assertions;
they are not that many independent source programs. Register/spill/reuse
totals include both default and zero-register audit reports.

New pressure tests preserve 8/9/12/20/24 input values through loops and
syscalls, retain full 64-bit high bits, and rotate 3/9/12 values through
cyclic PHIs with mixed register/stack locations. Accepted mutated CFGs are
not executed because they may not terminate. The deterministic precommit
SIGSTOP/SIGKILL and procfd publication hooks are test-only assembler flags,
absent from production binaries.

## Supported profile and remaining gates

The SSA path still accepts **one zero-argument integer function**, with
at most 1,024 records, 256 source vregs and 256 basic blocks; entry has no
predecessors. It supports the R294 arithmetic/comparison/checked-shift and
GETC/PUTC families, including general reachable branches, backedges,
critical edges and irreducible CFGs within those bounds.

The new allocator is real global CFG-aware GPR allocation for that profile.
Full-language HIR/SSA, multiple functions and recursion, call-aware GPR/XMM
allocation, ownership/reclamation, aggregate/FFI, float/fenv/debug/unwind,
CPU-adaptive SIMD, cross-generation QEMU and native self-hosting remain open.
QEMU is unavailable here and was not tested. The mature backend is retained;
normal `kru build` remains compatible and is not switched to this restricted
path. **Legacy retirement and Kru v1 remain blocked.**

## Reproduction

```sh
sh tools/development/rebuild_r295.sh
./kru cfg-native input.kru output.elf
./kru cfg-native input.kru reference.elf --stack-only
./kru emit-cfg-alloc input.kru output.kreg
./kru emit-cfg-ssa input.kru output.kssa
sh tools/development/run_r295_checks.sh --full
python3 benchmarks/r295/compare.py
python3 tools/development/verify_tree.py
```

`compiler/machine/WIDE295.md` specifies the allocation and audit format.
Benchmarks rewrite their result JSON, so reseal integrity manifests after
regenerating results. The ZIP must preserve Unix symlinks/executable bits.
Publication requires an O_TMPFILE-supporting filesystem, with procfs needed
for the unprivileged procfd linking route when AT_EMPTY_PATH is unavailable.
It fails closed without overwriting a destination. Atomic visibility does
not promise power-loss durability. Integrity manifests are unsigned local
consistency checks; the final archive checksum identifies delivered bytes.
