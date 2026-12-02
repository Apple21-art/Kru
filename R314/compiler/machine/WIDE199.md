# Kru R199 — multi-track native backend update

**Status:** tested, experimental Linux x86-64 wide Machine compiler; not a
complete unified language implementation. Production compilation remains
freestanding x86-64 machine code and Linux syscalls, without C, LLVM or Python.

## Compiler pipeline

`KRMAC178/KRMTYP78 -> verifier -> R198 CFG threading -> R182 typed folding
-> R197/R198 local CSE -> reachability/DVE -> R194 loop interval closure
-> R199 stable interval ordering -> R194 stack coloring -> R195 hot GPR seed
-> R199 leaf-only eligibility -> R196 interval register reuse (3 or 5 GPRs)
-> R199 compact frame emitter -> Linux ELF64`

### Leaf caller-saved register bank

The existing callee-saved RBX, R14 and R15 assignments are preserved. R199
also permits R10 and R11 **only** if every surviving Machine instruction in
the current function belongs to an explicitly whitelisted scalar integer or
control-flow group. CALL, I/O, memory syscalls, buffer operations, floating
operations, and unknown future instructions disable this extension for the
whole function. The native fixed-point interval closer must succeed. The
existing interference test prevents overlapping values using the same GPR.

The extra registers are caller-saved under SysV and intentionally **not**
restored. A function with a CALL cannot select these registers, so no caller
expects a live value in R10/R11 to survive a callee. Syscall-free leaf
functions never emit an instruction that overwrites the extra bank except
the compiler-assigned loads/stores. The pooled slice descriptor state stays
in R12/R13, unchanged. This is not an unrestricted global scheduler, spill
insertion pass, or cross-function register coalescer.

### Frame allocation ordering

R194 already closes conservative value intervals across backward CFG edges.
Previously its greedy frame-slot allocator colored in virtual-ID creation
order, which can differ from the final first-mention ordering after loop
closure. R199 stably counting-sorts intervals into their final start order,
using O(number of values + function records) time and fixed-size scratch.
It leaves every original interval and conflict check intact. Invalid
metadata, a loop-analysis budget exhaustion, or other conservative aborts
retain the unique-slot fallback.

### Machine-code generation

* `sub rsp, imm8` for exact aligned frame reservations no larger than 127
  bytes; otherwise the original full 32-bit immediate is emitted.
* Signed 8-bit RBP-relative displacement encodings for load/store frame
  offsets in [-128,-1]. Larger offsets retain signed 32-bit displacement.
* Redundant full-width `MOVE` stores can be omitted when the source and
  destination demonstrably refer to the same promoted physical register.
  The accumulator still receives the value, preserving the next-instruction
  reuse peephole. Narrowing and 32-bit copies keep their original behavior.

The new encodings are available on baseline x86-64 CPUs; no AVX, BMI, or
CPU dispatch is introduced. Shorter instructions can reduce I-cache
footprint but do not establish a general runtime speedup.

## Validation

```sh
sh tools/development/rebuild_r199_native.sh
KRU_R198_REF=/path/to/pristine-R198/kru-wide180 \
    sh tests/r199/integrated_backend.sh
./kru --version
./kru bootstrap
```

The test suite covers both promoted caller-saved registers, exclusion from
syscall functions, 16-argument SysV calls, recursion, checked large-buffer
traps, 64-bit integer loops, 100 generated CFG programs, and differential
exit status/stdout. The inherited R198 through R180 suites are run by the
full rebuild script. A mnemonic-based instruction scan is not QEMU CPU-model
execution or a formal instruction-set guarantee.

**Still absent:** unified full-language HIR/SSA, full liveness/interference
allocation with split/spill scheduling, complete aggregate/FFI ABI,
borrowing/ownership/reclamation, full IEEE floating semantics, general
interprocedural optimization, DWARF, runtime CPU multiversioning, ARM and
QEMU cross-generation certification.
