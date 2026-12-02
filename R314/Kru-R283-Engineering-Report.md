# Kru R283 — Native Machine CFG branch and PHI-linker milestone

**2026-11-18 · Linux x86-64 · Native assembly · Opt-in execution oracle, not the production backend**

## Result

R283 continues from the R282 spill-backed PHI Machine code emitter. It adds a
syscall-only **native ELF linker**, `kru-phi-cfg-link`, implementing the next
bounded Machine CFG integration contract: **two distinct predecessor-specific
PHI edge fragments, an actual conditional branch, critical-edge placement,
patched `rel32` successor jumps, and a common successor** in one valid,
standalone x86-64 executable.

The completed ELF executes both paths and outputs the selected 64-bit PHI slot.
The test values can be independently supplied to the source and destination
slots. The linker validates every instruction that it imports from R282,
including typed slots, unique SSA identities, copy displacement encodings and
trailer bytes, before emitting an executable. It does not emit an executable
when any packet fails validation.

**Important distinction:** the generated ELF is a minimal Machine CFG test
harness built from real PHI transfer fragments. The live SSA definitions and
full Machine instructions of the corresponding Kru source program are **not**
rewritten into this ELF. The existing `wide-native`, `ssa-pair-native`,
`ssa-dce-native` and production `build` paths stay unchanged. R283 does not
implement lifetime-aware physical GPR/XMM allocation, general critical-edge
rewriting in arbitrary Kru functions or a complete SSA-to-Machine backend.

## Implementation

- **Assembly source:** `compiler/machine/tools/phi_cfg_link283.S`.
- **Native executable:** `.kru-current/kru-phi-cfg-link`, shipped as the sixth
  image of an immutable, versioned generation. The other five native images
  retain their R282 behavior; backend, R279 scheduler, R280 lowerer and R282
  fragment producer are byte-identical for the default resource profile.
- **Wire protocol:** `KCFG283!` v1 contains a 32-byte header, typed frame
  initializers, and two validated R282 `KMCF282!` packets. See
  `compiler/machine/WIDE283.md` for complete offsets, bounds and failure codes.
- **Machine CFG:** reserves the R282 16-byte-aligned frame; loads all SSA slots;
  evaluates a condition before transfers; redirects true/false predecessor
  edges to distinct copy blocks; patches both successor jumps; writes the
  observed 64-bit PHI slot and exits. Both imported fragments retain the R282
  preserved `R11` and bank-consistent transport contract.
- **ELF hardening:** ELF64 ET_EXEC, fixed entry `0x401000`, one RX PT_LOAD,
  separate RW/non-executable PT_GNU_STACK, no writable-executable program
  segment or runtime interpreter. Executable bytes are checked against the
  complete allowed R282 stack-copy instruction sequences, not just packet magic.
- **Release integrity:** staged rebuild, private backend hash pin for CLI
  assembly, shared kernel writer lock and single-pointer generation selection;
  the installed root backend and hash are not rewritten by ordinary rebuilds.
  Pre- and post-publication rollback tests remain included.

## Verified correctness

| Verification | Observed result |
|---|---:|
| R283 generated-ELF execution assertions | **3,018 passed** |
| R283 malformed packet rejection corpus | **3,202 rejected**, no observed crashes/partial outputs |
| R283 publication, rollback and pinned generation tests | **69 assertions passed** |
| Rebuild entrypoints reject concurrent writers | **92/92 passed** |
| Inherited historical R242–R271 scripts | **35/35 passed** |
| Retained R282 executable Machine PHI test | **31,768 passed** |
| Retained R281 64-bit call-return regression | **2,781 passed** |
| Retained R280 edge export/scheduler integration | **17,470 passed** |
| Retained R278 DCE regression | **747 passed** |
| Retained R277 DCE regression | **3,108 passed** |
| Retained R276 cyclic SSA regression | **1,296 passed** |

The new independent oracle tests true/false branch selection against expected
simultaneous PHI copy semantics, including real `ssa-edge-native` results for
critical joins, loop-carried PHIs and an f64 branch, 120 randomized typed
multi-copy graphs and a 4,096-record stress input containing two 2,048-copy
edges. Directly executed generated ELFs expose full u64 values, not only low
8-bit process exit codes. A release smoke test exercises both branches of a
real-source join before publishing any generation.

A real critical-edge fixture used the **same imported PHI join** on both paths:
when selected true it produced `111`, while false produced `222`, exactly as
initialized at the source SSA locations. This verifies edge choice and real
Machine code placement. It does not establish general source-language parity.

## Local microbenchmarks

These measurements are **native linker process launch + packet verification +
ELF serialization**, not complete Kru compilation or generated application
speed. Measurements are small enough to be affected by host scheduling.

| Synthetic linker workload | Input bytes | ELF bytes | Median (ms) |
|---|---:|---:|---:|
| Two-edge small critical join, 65 runs | 308 | 4,271 | 0.3524 |
| Two 2,048-copy edge blocks, 27 runs | 204,878 | 94,213 | 0.4944 |

See `R283-Benchmark-Results.json` for minima, maxima and repetition counts.
Output ELFs use a correctly sized R282 spill frame; there is no demonstrated
application-speed or general register-pressure improvement. The linker uses
bounded BSS rather than dynamic allocation; the single input and output
buffers are each capped at 1 MB.

## Release and reproducibility

```sh
sh tools/development/rebuild_r283.sh
python3 tests/r283/test_native_cfg_link.py
python3 tests/r283/test_malformed_cfg.py
python3 tests/r283/test_generation_publisher.py
python3 tests/r283/test_shared_writer_lock.py
python3 tools/development/verify_tree.py
```

The `r283_cfg_fixture.pl` helper generates exact true/false KCFG input packets
for the source-derived smoke fixture. It is an offline build/test utility, not
part of the production compiler runtime.

The final distributable archive is separately extracted, its SHA-256 and
symbolic-link inventory audited, and the six native executables rebuilt and
retested on the extracted tree. The manifest is locally consistent but
**unsigned**: it is not a cryptographic origin signature, power-loss
consistency proof or verification on non-x86 hardware.

## Mandatory gates still blocking Kru v1 and legacy retirement

1. Materialize **all** SSA instructions and definitions into native Machine
   basic blocks, maintaining typed use-def and effect ordering.
2. Run ABI-aware, lifetime/interference-based **GPR and XMM physical register
   allocation** with live-range splitting, stack spilling and call-clobber
   preservation; do not infer interference from PHI edge records alone.
3. Replace branch targets and insert PHI moves in actual compiled functions,
   including arbitrary loops, critical edges and exceptional paths.
4. Verify aggregate/FFI ABIs, floating-point edge cases, ownership and
   reclamation, DWARF, multiversioned CPU dispatch, optimizer correctness,
   source semantics, bootstrap and cross-generation/QEMU parity.
5. Retire the legacy compiler only after explicit feature, execution, debug,
   performance and deterministic rebuild parity — never as a forced upgrade.

**R283 is a verified native Machine CFG execution milestone, not finished Kru v1.**
