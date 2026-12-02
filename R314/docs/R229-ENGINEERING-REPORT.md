# Kru R229 native compiler performance

R229 reduces compile latency and resident memory in the assembly-native Linux x86-64 compiler. The largest measured improvement was the 5,300-assignment build, which took 5.185 ms at the median and 2.375 MiB peak RSS. Strict CFG SSA also compiled and ran the fixture with 1,800 locals live across a loop.

## Start-to-finish build measurements

Both releases ran on one virtual CPU of the same Intel Xeon Platinum 8573C host under Linux. Every timing includes process launch and exit. Builds include source or packet reads, verification, optimization, code generation and closed output files in the filesystem cache. Each column uses 40 retained warm samples in five alternating batches. P95 uses the nearest rank. Peak RSS is the largest Linux `wait4` reading in the retained runs. Small RSS values reflect the kernel's accounting granularity.

| Direct wide build | R228 p50 ms | R229 p50 ms | R228 p95 ms | R229 p95 ms | Peak RSS R228 → R229, MiB | Generated ELF R228 → R229, bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Return a constant | 0.352 | 0.218 | 0.559 | 0.426 | 0.625 → 0.500 | 319 → 319 |
| Dynamic equality at a join | 0.508 | 0.361 | 0.686 | 0.633 | 0.875 → 0.625 | 466 → 466 |
| Rotate three values in a loop | 0.747 | 0.383 | 0.910 | 0.524 | 1.250 → 0.625 | 715 → 618 |
| Six-argument Linux syscall | 0.653 | 0.366 | 0.789 | 0.482 | 1.125 → 0.625 | 695 → 695 |
| Mixed ABI, 16 args with owned buffers | 1.182 | 0.678 | 1.647 | 1.037 | 1.750 → 0.750 | 2,490 → 2,490 |
| Arithmetic kernel source | 0.864 | 0.498 | 1.038 | 0.721 | 1.375 → 0.750 | 1,077 → 821 |
| 5,300 straight-line assignments | 33.320 | 5.185 | 38.712 | 5.844 | 31.563 → 2.375 | 319 → 319 |
| 180 locals across a loop | 4.793 | 2.112 | 5.662 | 2.389 | 2.625 → 2.250 | 25,807 → 19,332 |
| 750 locals across a loop | 21.075 | 9.168 | 22.450 | 12.129 | 4.750 → 2.875 | 79,802 → 79,776 |
| 1,800 locals across a loop | 65.348 | 26.339 | 67.148 | 27.526 | 15.250 → 4.000 | 191,162 → 191,136 |

The last two R228 rows include a retry through the legacy compiler after SSA reached its capacity. The equivalent R229 builds successfully complete SSA. Strict SSA with 750 and 1,800 locals rejected both inputs in R228. R229 compiles them in 9.126 and 27.199 ms respectively and passes the runtime witnesses with all-zero input.

### Public commands and IR replay

| Operation | R228 p50 ms | R229 p50 ms | R228 p95 ms | R229 p95 ms |
| --- | ---: | ---: | ---: | ---: |
| Constant, `wide-build` | 0.694 | 0.421 | 0.857 | 0.584 |
| Constant, `build` | 3.157 | 1.396 | 4.200 | 1.673 |
| Constant, `fast-build` | 2.115 | 0.944 | 2.324 | 1.081 |
| Constant, `run` | 2.987 | 1.433 | 3.320 | 2.748 |
| Constant, `fast-run` | 2.160 | 1.086 | 2.720 | 1.334 |
| Loop rotation, `build` | 2.863 | 1.149 | 3.219 | 1.323 |
| 750 locals, `build` | 23.508 | 9.823 | 37.068 | 10.677 |
| 5,300 assignments, source → strict SSA ELF | 32.532 | 5.234 | 35.637 | 5.621 |
| 5,300 assignments, source → SSA packet | 11.567 | 2.779 | 12.802 | 2.954 |
| 5,300 assignments, HIR packet → ELF | 31.854 | 4.400 | 33.504 | 5.028 |
| 5,300 assignments, lowered Machine packet → ELF | 20.771 | 1.892 | 21.939 | 2.110 |
| Bootstrap with artifacts present | 13.067 | 5.445 | 13.748 | 6.387 |

IR replay starts with an existing packet. Add the export command's cost for a two-command workflow. The direct and public timing tables come from separate paired runs, so subtracting their medians does not isolate any specific phase.

### Generated code

| Arithmetic kernel, 5 million iterations | R228 | R229 |
| --- | ---: | ---: |
| Runtime median | 51.215 ms | 43.050 ms |
| Runtime p95 | 57.931 ms | 44.521 ms |
| Peak process RSS | 512 KiB | 512 KiB |
| ELF | 1,077 bytes | 821 bytes |
| Exit status | 44 | 44 |

This fixture took 15.9% less time and its ELF is 23.8% smaller. In a separate paired run of the same fixture on this host, the original R227 wide compiler produced an 835-byte ELF that ran in 44.605 ms at the median. The R229 ELF ran in 43.220 ms in that pair. These measurements cover the bundled arithmetic kernel. Application I/O, buffer-fill throughput, hardware-cold storage, and the Ryzen 9 9950X are outside the measured set. Process RSS is distinct from the simultaneous resident memory of a process tree.

## Implementation

- **Block-level SSA construction.** Rename values locally with a stamped map and retain compact definitions at block exits. Memoize reaching definitions at block starts, maintaining predecessor-edge provenance at joins. Earlier graph modes continue through their existing construction path.
- **Block-level definite assignment.** Store one outgoing row per reachable basic block and intersect predecessor facts on entry. Scan instruction uses and definitions in execution order. A one-block function needs no per-block row allocation. Final verification skips deleted records when reserving value IDs.
- **Fewer PHI moves.** Compatible live scalar versions of a single mutable variable share its Machine home. The parallel-copy scheduler still handles remaining copies. For larger stack-slot allocation requests, a minimum tree finds the first available color in the existing allocation order.
- **Faster pinned-image verification.** The driver accelerates SHA-256 via CPU feature dispatch and retains the scalar SHA-256 path for baseline CPUs. It checks the backend digest before executing the image. The default driver still attempts the narrow compiler when that command supports it. Use `wide-build` to explicitly choose the wide path.
- **Stable release gates.** The disassembly checks now match the actual mnemonic column. A temporary directory named `/tmp/vector` previously tripped the baseline ISA scan despite identical output bytes.

The new verifier, SSA builder, lowering and SHA core are x86-64 assembly. Python and C files in the benchmark directory are development fixtures and measurement tools.

## Disk and virtual memory

| Component | R228 bytes | R229 bytes |
| --- | ---: | ---: |
| Native driver, `kru` | 44,064 | 44,072 |
| Wide backend, `kru-wide180` | 90,832 | 90,832 |
| Wide driver and backend together | 134,896 | 134,904 |
| Wide backend zero-initialized virtual data, `.bss` | 20,262,192 | 20,882,720 |

The wide pair used 131.74 KiB on disk and compiled the constant, loop and syscall fixtures through both public wide commands from a two-binary directory. The full kit also includes source, libraries, legacy assets, bootstrap stages, tests and performance evidence. The larger declared virtual data section is separate from the peak resident memory measured above.

## Verification and reproduction

The release gates exercise strict SSA across 191, 750 and 1,800 live loop locals, the assignment stress fixture, 2,500 independent Machine CFG examples, 2,800 ownership and overlap cases, 768 generated source results, and inherited PHI, ABI, stack, floating-point, optimizer and bootstrap checks. The SHA oracle exercises known answers, a 100,000-digest Monte Carlo, differential and segmented inputs, guard pages and the ABI independently for both the accelerated and scalar paths. The public driver rejected a modified backend with status 78 and did not publish an ELF.

Run `sha256sum -c SHA256SUMS` to verify the extracted files. Run `sh tools/development/rebuild_r229_native.sh` to rebuild the compiler and execute the release suite. The compiler builds with GNU binutils. The development oracles also use a POSIX shell, Python 3 and standard toolchain utilities.

To repeat the paired benchmarks in a separate directory, set `KRU_R228_ROOT` and `KRU_R229_ROOT` to the two extracted kits and run:

```sh
bench_dir=$(mktemp -d)
cp -R "$KRU_R229_ROOT/benchmarks/r229/." "$bench_dir/"
cc -O2 -Wall -Wextra -Werror -o "$bench_dir/runner" "$bench_dir/runner.c"
KRU_R228_ROOT="$KRU_R228_ROOT" KRU_R229_ROOT="$KRU_R229_ROOT" python3 "$bench_dir/compare.py"
KRU_R228_ROOT="$KRU_R228_ROOT" KRU_R229_ROOT="$KRU_R229_ROOT" python3 "$bench_dir/replay.py"
```

Raw timings, per-run exit statuses, CPU time, page faults and RSS are in `benchmarks/r229/results.json` and `benchmarks/r229/replay-results.json`. Source, graph and workspace limits still apply, and the automatic wide path can retry the legacy backend on limits outside the tested shapes. This release carries forward the R228 language and platform conformance scope described in `docs/R228-ENGINEERING-REPORT.md`.

| R229 binary | SHA-256 |
| --- | --- |
| `kru` | `bdae3bcaa4c1bb51305b841f84f8027d7cfb68d03c19d27c01a08a4d4152220b` |
| `kru-wide180` | `fbb6975f0f25c353e2e5a0c00004766a2207fcd16946f264cb11868b6c4e2c66` |
