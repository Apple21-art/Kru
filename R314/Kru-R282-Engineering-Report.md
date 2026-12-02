# Kru R282 — Native Machine-CFG PHI edge-block code generation

**2026-11-18 · Native x86-64 assembly · Opt-in development subsystem · Kru v1 remains incomplete**

## Scope

R281 corrected 64-bit CALL result width; R280 exported verified predecessor-specific SSA PHIs; R279 scheduled parallel copies. R282 implements a new syscall-only native executable, `kru-phi-machine`, to connect verified SSA edges to **relocatable x86-64 Machine copy-block instructions**, with conservative 64-bit spill locations and explicit critical-edge metadata. The production `build`, SSA proof, and inherited IR32 code emitter are not replaced.

The new component builds from `compiler/machine/tools/phi_machine282.S` using GNU `as`/`ld` at development time and runs without C, LLVM, Python runtime, dynamic linker or garbage collection. All previous four release executables are preserved (the backend and both PHI helpers byte-identical to R281). The native CLI version banner is updated and the R282 versioned generation publishes **five** executables together.

## Actual work completed

- Parses and validates the bounded `KSED280!` predecessor-edge manifest; indexes all PHI identities from the chosen function, including identities on other edges, for deterministic 32-bit key -> spill-slot mapping.
- Rejects inconsistent GPR/XMM class assignments, reserved/zero value IDs, malformed packets, duplicate same-edge destinations, impossible edge selections, and exhausted resource budgets before emitting any stdout.
- Schedules the selected edge with the verified R279 parallel-copy routine, preserving simultaneous semantics through swaps, cycles and shared sources. The independent machine slot map includes two typed scratch slots.
- Encodes actual executable x86-64 load/store Machine instructions for every scheduled move, using `RBP`-relative frame slots. R11 is saved/restored, flags remain unchanged and f64 values are copied bit-exactly without changing XMM registers.
- Adds a trailing `jmp rel32` relocation to the successor and an explicit synthetic split/virtual edge-block descriptor. Short stack offsets use disp8 instructions; far offsets use disp32.
- Builds and atomically publishes a versioned five-executable generation under a cooperative rebuild lock, with all root launchers and installed SHA pin unchanged.

### Key correctness boundary

The `KMCF282!` output contains **real x86-64 code fragments** and an explicit spill frame contract, not merely SSA metadata. However, it **does not yet insert those instructions into generated Kru ELFs**, patch the successor jump, redirect source branch edges, or rewrite SSA definitions to populate their new stack slots. The output is therefore a validated Machine CFG fragment, not a full-function machine compiler. The spill-backed scheme is a correctness-first allocation fallback, **not** lifetime-aware general physical GPR/XMM register allocation.

Consequently, it would be incorrect to claim general register allocation, spilling of arbitrary function instructions, critical-edge rewriting in the published ELF, or legacy backend retirement as complete.

## Reproduced semantic evidence

The R282 oracle actually executes newly generated x86-64 fragments in isolated memory. It checks the exact encoding, typed layout, full 32-bit identities, type separation, preserved observable values, simultaneous-copy semantics and consistency with R279's independent native output. Real Kru source files supply edge manifests for an `if` join, a loop with PHIs, and an f64 branch return. A synthetic 4096-copy cycle stresses maximum copy count.

| Test area | Verified result |
|---|---:|
| R282 native executable PHI code generation | 31,768 assertions passed |
| R282 malformed packet corpus | 2,000 tested; no observed crashes or invalid partial outputs |
| R281 64-bit result correctness | 2,781 passed |
| R280 SSA edge integration | 17,470 passed |
| R279 parallel-copy scheduling | 187,135 passed |
| R278 forward-only DCE | 747 passed |
| R277 DCE | 3,108 passed |
| R276 cyclic SSA | 1,296 passed |
| Historical R242–R271 | 35/35 scripts passed |
| R282 five-executable publication and rollback | 43 assertions passed |
| Cooperative lock across historical rebuilders | 91/91 passed |

### Local performance (limited)

A real branch-join edge produced a **50-byte** x86 block rather than **80 bytes** under a fixed 32-bit-displacement encoding (37.5% smaller). That block uses 112 bytes of reserved spill frame storage. A 4096-copy cycle produced 4097 scheduled moves and 57,272 bytes of code in a 32,784-byte spill frame. Local 35-invocation median end-to-end helper times were approximately 0.280 ms and 0.768 ms, respectively, including process creation, input and output. These are **helper measurements**, not whole compiler latency or generated application speedups. See `R282-Benchmark-Results.json` for details.

## How to run

```sh
sh tools/development/rebuild_r282.sh
./.kru-current/kru ssa-edge-native source.kru source.elf > edges.ksed
./.kru-current/kru-phi-machine 0 < edges.ksed > edge-0.kmcf
python3 tools/development/inspect_r282_machine.py edge-0.kmcf
python3 tests/r282/test_native_phi_machine.py
./kru verify
```

The first output ELF is still generated by R281's proven IR32 emitter. The second output is the new independent native Machine block. The manifest and ELF are not an atomic two-output transaction. Refer to `compiler/machine/WIDE282.md` for the precise binary protocol and relocation contract.

## Final archive verification

The sealed working kit was extracted into an independent directory. `verify_tree.py` verified **5,299 regular-file SHA-256 entries, 654 symlinks and 93 native pin/inventory references** before and after the native R282 rebuild. The compiler, CLI and three PHI tools built reproducibly from the extracted source; the new Machine fragment suite (31,768 assertions), malformed-packet corpus (2,000 inputs), R281 return suite (2,781), R280 edge suite (17,470) and R279 scheduler (187,135) all passed inside the extracted tree. The ZIP CRC check also passed. These are local consistency checks, **not** a cryptographic signature or proof of power-loss durability.

## Architectural gates still blocking v1

The next substantial integration must consume real SSA definitions and uses to reconstruct a complete Machine CFG, allocate GPR/XMM live ranges (with ABI-aware spills and rewrites), provide stable ownership/lifetime semantics, insert the emitted predecessor-edge blocks, split critical edges, apply branch/JMP relocations and regenerate executable ELFs. Those programs must then pass independent semantic, FP/aggregate/FFI, debug, differential, performance and bootstrap/QEMU tests. **R282 deliberately preserves the mature production compiler and blocks legacy retirement.**
