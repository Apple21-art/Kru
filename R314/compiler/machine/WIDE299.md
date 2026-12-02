# R299 — native GF(2)-affine word recurrences

The assembly scalar SSA compiler can now summarize word transformations
`f(x) = A*x XOR c` over GF(2). This includes xorshift compositions, constant
masking, valid logical/arithmetic shifts and suitable OR recombinations. The
existing affine-integer, per-bit Boolean and rotate selectors retain priority.
No competitor compiler/library is used by Kru's production commands.

## Domain and refusal boundaries

The R298 loop proof remains mandatory: one zero-argument integer function,
constant signed-i32 entry/bound/positive stride, checked final increment, one
accumulator, one header/body block, a unique preheader/body entry, no escaping
body values and no effects or unproved traps. All four accumulator types are
supported. Limits remain 1,024 records, 256 source variables and 256 blocks.

The fallback handles XOR of linear maps, AND with a constant map, constant
OR masks and OR maps whose possible nonzero output bits are disjoint. OR
support includes affine bias bits; ignoring them would be unsound. Multiplying
or adding variable maps, nonlinear AND/OR, outside variable dependencies,
dynamic shifts, invalid shift counts, calls and I/O in the body are refused.
Shift counts must be typed literal-backed constants proved by the existing
constant folder. Arithmetic shifts replicate the sign bit of the actual word
width; they are linear bit maps, without C signed-overflow assumptions.

The compiler represents maps as columns, composes/exponentiates them using
baseline integer instructions, and retains the original conservative allocation.
The powered result is reduced to an existing constant/identity, diagonal mask
or pure rotation form when possible. Otherwise, a general matrix requires
at least 128 iterations and the heuristic budget
`N*(body_operations+3) >= 16*width+64`. The heuristic is explicit and tested;
it is not proof that every accepted program is faster or smaller. Declined
loops retain their existing emitted bytes. Valid reduced forms may be used
below the general-matrix threshold.

The symbolic matrix arena is bounded by ordinary SSA IDs (1,025 slots), with
a separate identity slot for the accumulator PHI. Header matrices are retained
in 256 bounded slots. Neither the full SSA PHI capacity nor arbitrary input
sizes drive an unbounded matrix allocation. Deep chains are tested at the
ordinary-record cap and one past it.

## Generated kernel

General matrices embed 32 or 64 read-only qword columns in the existing RX
load segment and jump around those bytes. RIP-relative addressing makes the
table independent of compiler-process addresses. The generated loop visits
all columns in order, uses a mask for each input bit, XORs the selected
contribution, and runs exactly width iterations. It needs no BMI/POPCNT/AVX
or extra ISA dispatch. This describes the kernel structure; it is not a
constant-time cryptographic guarantee for the entire executable.

RAX/RCX/RDX/RSI/RDI/R11 are nonpersistent scratch in this zero-argument profile;
the persistent GPR bank and R12 frame base survive. The accumulator, final
counter and any materialized predicate receive their proper final values,
then actual exit-edge PHI transfers run. Stack-only mode uses the same
transformation with its existing homes. The stack remains nonexecutable.

## Audit version 2

`emit-cfg-loops` now emits `KLOP297!` **version 2**. The 24-byte header and
72-byte base records keep their layouts. Existing kinds 1/2/5 retain their
meanings. New kind 3 uses these fields:

| Field | Kind-3 meaning |
| --- | --- |
| Width | 32 or 64 |
| X | Byte offset from packet start to this plan's matrix columns |
| Y | Powered affine XOR constant |
| Reserved | Zero |
| Appendix | Width little-endian u64 columns; upper bits zero for width 32 |

All base records precede the matrix appendices, which occur in accepted-header
order without gaps, overlap or trailing bytes. Counts, widths and offsets are
checked before reading any column. These are audit outputs, never accepted
code-generator inputs. A version-1-only reader must reject version 2.

The upgraded `verify_loop_summaries298.py` preserves its path for callers and
accepts both versions. It derives row matrices and affine parity from canonical
typed SSA, independently of the assembly column implementation, then checks
powers, guards, allocation, matrix fields and profitability policy. It also
checks compact reductions of maps derived through the new domain. The verifier
does not prove arbitrary ELF, frontend correctness or inventory completeness;
actual execution and ELF/table-placement tests remain separate.

## Verification and external references

New tests compare every result/counter bit, final predicates, ordered effects,
traps, input/EOF signatures, GPR/spill paths and frozen native references.
They exercise shifts, affine constants, zero/small/large/huge trip counts,
thresholds, nonlinear refusal, OR bias overlap, nested/mixed-width summaries,
maximum symbolic arenas, packet corruption and RX table addresses. Failed new
cases are preserved under `evidence/r299/failures` for investigation.

Full verification additionally requires an external `qemu-x86_64` or
`KRU_QEMU_X86_64`. The backend is invoked directly under each emulated CPU,
then compared byte-for-byte with native compilation and its outputs executed
under that model. This avoids claiming that a guest CLI's native child was
emulated. The coverage is limited to the changed integer backend/kernel, not
physical CPU performance, other architectures or complete language support.

The fresh scorecard compares 20 full-state programs with external GCC and
Clang at -O2/-O3 generic x86-64 and -O3 host ISA settings. Clang/LLVM and QEMU
are development references only and are not bundled in the compiler kit.
All losses/unresolved cases, code size, compiler memory scopes and unmeasured
categories are retained. Full-language v1 and universal competition remain
blocked; the mature compiler remains required.
