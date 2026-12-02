# Kru R194 — native control-flow-aware stack-slot allocation

12 November 2026 · Linux x86-64 · Experimental compiler release

## Summary

R194 continues directly from the full R193 assembly-native source and typed
Machine backend. It adds an intraprocedural lifetime analysis and physical
frame-slot coloring in `compiler/machine/wide194_slots.S`. This replaces the
prior one-stack-slot-per-virtual-ID reservation for functions whose value
lifetime intervals can be closed safely over their control-flow loops.

The compiler's IR format, source syntax, exact return behavior, runtime
syscalls, 64-bit buffers, pooled zero-copy views and overlap-safe copying
remain unchanged. Its generated executables still target Linux x86-64-v1.
No C, Python, LLVM, runtime interpreter, or system assembler participates in
production source or typed Machine compilation. The **developer rebuild**
uses GNU `as`, `ld` and Perl solely to rebuild native binaries and pin hashes.

## Machine algorithm and safety boundary

Following verified Machine input, typed optimization, CFG reachability and
pruning, the pass walks surviving records to derive conservative lifetime
intervals for all mapped virtual value IDs. Formals begin at function entry;
call operand ranges and every potentially referenced value are included.
All surviving backward edges are recorded, and any lifetime intersecting a
backward region is expanded to cover that region, repeated to a fixed point.
The process ensures that a value with an apparent short linear span cannot
have its frame location overwritten by another value needed in a later loop
iteration. Forward control flow requires no additional extension because
an interval from first to last mention already encloses its linear span.

A greedy allocator assigns frame slots only when the preceding interval ends
strictly before the next begins. This is conservative: some mutually exclusive
branch-local values remain in separate stack slots. To control compile time,
analysis falls back to the original unique slot mapping for >4095 backedges,
more than 16 closure rounds, or a million edge/value pairs. There are no new
runtime dependencies or semantic traps due to allocation decisions.

**Important:** This is a real compiler backend stack-frame allocation pass,
not general-purpose **CPU register allocation**. It does not introduce full
HIR/SSA, phi nodes, virtual registers bound to multiple GPRs, instruction
scheduling, or a sophisticated spill model. The existing RAX reuse peephole
remains intact. It is deliberately narrower than those unfinished subsystems.

## Performance and resource interpretation

A deterministic function with 500 dependent `n+1` operations (input from
another function) previously reserved 12,016 bytes of stack under the R193
backend and now reserves 32 bytes. The return value stays 249 when called
with 5. This is a **frame footprint reduction**, not a claim of equivalent
compiler throughput speedup, CPU register allocation, or a 375x execution
speedup. Both compiler versions emitted a 22,389-byte executable in this
specific case; native instruction count need not decrease merely because
frame offsets are reused.

## Checks executed in this build

| Test | Observed |
| --- | --- |
| R194 frame coloring against R193 reference executable | 79 checks passed |
| R194 standalone reproducible assertions | 71 checks passed |
| R193 new 64-bit buffer operations including optional 5 GiB sparse mapping | 75 passed |
| R193 raw typed Machine positive/negative gates | 3 passed |
| R192 pooled view descriptors | 11 passed |
| R191 native views / independent overlapping slice matrix | 47 / 210 passed |
| R190 bulk operations / native I/O | 36 / 267 passed |
| R189 corrected native buffers/f64 suite | 176 passed |
| R188 native narrow integer/input | 88 passed |
| R185 multi-function and fallback | 27 passed |
| R184 automatic wide fallback | 56 passed |
| R183 growth/loop tests / sparse CFG cases | 90 / 700 passed |
| R182 optimizer, CFG/pressure/trap/checked arithmetic | 267 passed |
| R180 source+wide and scalar differential | 17 / 120 passed |
| R181 native check | passed |
| Native CLI/bootstrap and compiler baseline-ISA mnemonic scan | passed |

The reference R193 backend for differential tests was taken from the
independently extracted R193 archive, not rebuilt from the modified R194
source. Tests that rely on the ordinary public CLI ran after its binary was
rebuilt and rebound to the new wide compiler hash pin.

QEMU x86-64 CPU-model execution was not performed; `qemu-x86_64` is absent
from this build environment. No 1 TiB memory mapping was verified. No claim
of across-generation binary certification follows from a static mnemonic
scan alone.

## Compatibility note: historical R189 test expectation

R193 intentionally removed the 1 MiB allocation ceiling, but the inherited
R189 shell suite still expected `buf(1048577)` to trap with exit 101. That
expectation also fails with an unmodified R193 compiler (it returns zero
normally). R194 updates the historical test to require valid >1 MiB buffer
allocation, access and return. This is a **test correction to match R193
semantics**, not a compiler regression hidden by changing the oracle.

## Reproduction and remaining work

```
sh tools/development/rebuild_r194_native.sh
sh tests/r194/native_stack_coloring.sh
KRU_R193_REF=/path/to/R193/kru-wide180 sh tests/r194/native_stack_coloring.sh
sh tests/r189/native_buffers_and_f64.sh
./kru bootstrap
```

This release is not a finished generalized language. Unified wide typed
HIR/SSA and phi insertion, real graph/linear-scan GPR allocation, broad
aggregate and FFI ABIs, ownership/deallocation and alias-safe lifetimes,
complete IEEE-754 semantics, source-level optimization across functions,
DWARF debugging, CPU multiversioning and non-Linux targets remain open.
Native 1 TiB buffer execution and QEMU old/modern CPU model runs also remain
unverified in this environment. SHA256SUMS/KIT.json are unsigned integrity
manifests, not publisher identity or authenticity proof.
