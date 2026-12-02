# Kru R303 engineering report

Kru now compiles multi-function scalar integer programs from source or IR32 through its direct SSA-to-x86-64 path. The R302 platform audit’s ordinary-call fixture now passes `cfg-native`. R303 also executes nested calls, non-tail recursion, mutual recursion, and loops containing calls through that path.

## Native implementation

Each function has a checked signature, CFG, SSA graph, register assignment and stack layout. The module linker patches direct machine calls after collecting function offsets. The allocator accounts for argument-register writes and caller-saved clobbers at read/write phases. A function saves the nonvolatile registers it uses. Eligible leaf functions omit their local frame.

Integer parameters use System V register and stack locations. The normalizer checks arity, types and argument spans before creating SSA uses. A direct return of a call can become a sibling jump when the incoming stack area has space. Self-tail recursion can re-enter the function body using the current frame. The public graph, allocation and loop inspection commands export a function directory and per-function payloads.

The generated ELF begins at offset 176. Repeated GETC or PUTC sites can share the same implementation across a module. The encoded argument moves target their allocated registers directly. The emitted programs use Linux syscalls and baseline x86-64 instructions.

## Measurements

All entries are medians of 21 measured warm rounds after two warm-ups, on one pinned logical CPU (AMD EPYC 9V74 80-Core Processor). The benchmark checks four output bytes and exit status on three inputs before timing. The timed input is byte 01. Both timings include process startup. Compilation includes any assembler/linker subprocesses. GCC and Clang may inline and transform the programs. All variants produce freestanding static Linux executables with non-executable stacks.

| Workload | R303 compile ms | Fastest GCC / Clang compile ms | R302 mature runtime ms | R303 runtime ms | Fastest GCC / Clang runtime ms | R303 ELF bytes | Smallest competitor ELF bytes |
|---|---:|---:|---:|---:|---:|---:|---:|
| recursive fibonacci | 0.868 | 23.98 / 57.34 | 21.441 | 4.230 | 1.278 / 2.138 | 539 | 348 |
| tail accumulator | 0.816 | 22.29 / 57.76 | 7.485 | 1.340 | 1.053 / 0.401 | 523 | 312 |
| loop call | 0.868 | 23.17 / 58.89 | 7.647 | 1.395 | 1.219 / 1.261 | 536 | 328 |

The C references use GCC 14.2 and Clang 19.1.7. Each runs at -O2, -O3 and -Os with standard linking, plus -Oz and -O3 with a compact GNU linker script and omitted section headers. The fastest compile, fastest runtime and smallest image can come from different configurations. The earlier standard-link comparison overstated Kru’s size advantage. The compact controls produced a smaller executable for all three programs. Compact layout, I/O sharing and direct argument moves reduced the Kru artifacts from 765, 756 and 763 bytes to 539, 523 and 536 bytes.

R303 compiled the three sources faster than every measured external configuration. The mature R302 wide compiler still compiled each of them faster than R303. R303’s generated code ran faster than the mature output on all three. Each workload had a GCC or Clang configuration with a lower runtime median. Individual timings vary. The raw scorecard retains all samples, reference source, source semantics, image hashes, compiler flags, linker policy and expected output. These three workloads cannot establish a compiler-wide ranking.

## Footprint

The shipped native backend is 168,656 bytes on disk and the CLI is 46,176 bytes. The backend contains 163,510 bytes of text, 208 bytes of data and 49,279,072 bytes of BSS. On these three sources the instrumented backend reached a 548 KiB resident high-water mark and a 50,016 KiB virtual peak. A separate wait4 capture recorded 540 KiB for Kru compilation and 256 KiB for the R302 mature route. Neither measure gives simultaneous peak memory for an entire process tree. The working ZIP includes compiler generations, sources, language libraries, tests and evidence.

## Correctness evidence

| Check | Observed result |
|---|---|
| Module tests | 84 accepted program fixtures in the main semantic suite, 452 native executions and 11,080 compared stdout bytes. An additional 204 executions used the frozen R302 mature compiler. |
| SSA and allocation | 170 graphs checked for dominance and call typing, 19,671 volatile intervals compared with the modeled clobbers, 267 allocation reports containing spills. |
| Invalid inputs and capacities | 888 diagnosed failures without output. The default 4,096-function directory succeeds and 4,097 fails. An oversized SSA audit fails while the corresponding executable fits. |
| Foreign ABI | 432 C-to-Kru-to-C round trips through GCC and Clang, 36 profiled images checked byte-for-byte against production, 18 sibling jumps and 18 ordinary calls checked in disassembly. |
| Stack and recursion | 100,003 self-tail iterations at 7, 8, 15 and 16 arguments, plus mutual recursion of depth 100,000 or greater, under a 128 KiB stack limit. |
| Compact I/O | 36 threshold combinations, 72 ELF layout checks, 204 executions covering bytes, EOF, traps and failed writes. |
| Emulation | Five QEMU x86-64 CPU models, 70 backend-produced byte-identical images and 190 executions with exact expected output and status. |
| Source patch | Patch applied to the published R302 ZIP. Seven rebuilt executable hashes matched the candidate R303 generation. |

The external ABI harness embeds verified function bodies, links them into a C test executable, and substitutes one callee with a checked bridge. This exercises actual register and stack conventions. Ordinary source-level foreign symbol import is still a separate capability. The native compiler independently enforces no-overwrite publication for both code and module audits.

## Remaining work

The new path covers direct scalar integer calls. Mixed integer/floating calls, pair and larger aggregate returns, ownership, variadics, indirect calls, full debug/unwind metadata, independently linkable module objects, additional targets and self-hosting remain open on the replacement backend. Source, normalized CFG and aggregate output budgets remain finite. The platform audit’s full parity and retirement gates remain open. The mature compiler is still required.

Read the native format specification, coverage matrix and individual result files for the precise supported profile. The separate clean-extraction audit records archive integrity, rebuild hashes and the full historical gate.
