# Kru R212 — Native priority GPR allocation (not full register allocation)

## Scope and invariant

R212 extends the **existing** R194–R199 native Machine backend, rather than
replacing it with a fictional complete SSA allocator. R194 calculates
conservative closed intervals over backward edges. R195 selects hot physical
frame colors for RBX/R14/R15; R196 assigns individual values to those registers,
plus R10/R11 only for the proven-safe call-free leaf subset.

R211's R196 pass considered a maximum of 96 extra hot candidate values and
rescanned every dense value both to pick the next winner and to detect
interference. The R212 replacement builds a max heap of all values with score
>= 8 and zero existing register assignment. The heap has **at most 16,384
nodes** and uses O(N) bottom-up construction and O(log N) pop. Score ties
prefer the lower dense value ID. Each of the five eligible GPRs has an
independent 16,384-byte occupancy map of its live instruction positions.

Accepted candidates must have a disjoint closed interval on the selected
register; for compatible functions the map admits up to five GPR assignments.
Incoming parameters and all R195-promoted values are seeded into occupancy
before further assignments. **Local** interval offsets are computed from the
function's first Machine record, including handling parameter positions at
zero; this prevents later functions from indexing outside occupancy storage.

A candidate is rejected if it overlaps every eligible physical register.
After 96 consecutive unsuccessful candidates, the pass stops rather than
continuing to search thousands of lower-scoring candidates with no demonstrated
payoff. Any successful assignment resets the counter. Thus the 96-**total**
candidate cap is removed, but this is still a conservative *heuristic* with an
adaptive budget; not every value is guaranteed a register. On exhaustion,
unaligned lifetimes, or unsafe R194 interval metadata, the existing correct
spill/frame mapping is preserved.

## CPU and production dependency budget

All new compiler logic is native GNU assembler assembly on Linux x86-64.
Generated programs use the same v1-compatible x86-64 instructions, source and
Machine IR formats, calling convention, registers, stack frame protocol and
runtime contracts as R211. No Python, C, LLVM, libc, linker or GC is required
to compile a Kru program with the included compiler binary. GNU `as`/`ld`,
shell and awk are used only during development rebuild and testing.

## Verification

- `sh tests/r212/native_priority_allocator.sh` — 38 standalone checks or 87
  with pristine R211 set as `KRU_R211_REF`.
- `sh tests/r212/native_highpressure_differential.sh` — 128 standalone
  compilation/execution checks, or 320 with pristine R211 reference, across
  32 high-pressure seeds in optimized and baseline modes.
- `sh tests/r211/branch_fuzz_differential.sh` — 256 deterministic checks.
- Complete inherited native R211–R180 regression suites, x86-64-v1 mnemonic
  checks and fixed-point native bootstrap.
- Both debug and optimized builds, with/without CPU baseline forcing, compare
  output and exit status against unmodified R211 when provided. Debug binaries
  are intentionally unoptimized and retain their exact R211 output size.

**Measured code size:** 180-variable, 12-updates/value source fixture:
optimized ELF 144,435 -> 142,055 bytes (2,380 bytes; 1.65% smaller), same
exit code 188 and output. No universal runtime-speed or compile-time-speed
claim. A second 620-variable scalar fixture produces identical executable
sizes and normal return status, with the adaptive saturation budget avoiding
an unnecessary search tail.

## Still not Kru 1.0

This is not full interference-graph allocation, arbitrary XMM allocation,
register live-range splitting, rematerialization, spill/reload scheduling,
complete HIR/SSA, ownership-safe reclamation, foreign aggregate ABI, or
cross-platform code generation. Those remain missing and require independent
implementation and acceptance tests. No QEMU validation is claimed.
