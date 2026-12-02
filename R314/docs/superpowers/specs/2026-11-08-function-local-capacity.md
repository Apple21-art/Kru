# R161 function-local compiler capacity

The owner asks to fix R160's global511-record limit and continue the math work,
with implementation choices delegated. Preserve the verified R160 snapshot.

## Selected architecture

Keep the legacy pipeline byte-compatible for existing small programs. For larger
source units, emit typed KRHIR161 and analyze each function in the existing SSA
workspace with local value identities. Keep global declaration signatures and
callee IDs separate from those local identities. Reassemble one typed Machine
program and emit/link all function bodies together. No C/LLVM/Python production
compiler and no source partitioning into incorrectly linked independent _starts.

Alternatives rejected: increasing all SSA grids and IDs (quadratic storage and
ID collisions); R150 wrapper (restores the same global511 carrier); linking the
existing per-function ELF wrappers (_start-only objects cannot bind calls).

## Explicit remaining wire/resource bounds

Global functions1..256 (u8 callee identity); global HIR/Machine records1..65535
(u16 descriptor starts/counts); per-function HIR and Machine records<=511; source
vregs<=254/function,source parameters<=12. The511 bound becomes local analysis,
not a composition limit. No claim of unbounded source or first-class arrays/floats.
Resolver module budget becomes256 so current real+discrete math can compose.

Machine global vectors/relocations grow linearly with actual program size; local
vreg interference and SSA CFG/predecessor/PHI caches are reused per function.
No quadratic global SSA allocation. Preserve small-program behavior and measure
rather than assume memory or speed gains. Source bytes stay<=16MiB.

## KRHIR161

Same little-endian shape as typed KRHIR062, but magic KRHIR161. Header:
magic8,F:u32,N:u32; F directories of8B `(first:u16,count:u16,argc:u32)`; N8B
HIR records; typed sidecar KRHTYP62,F:u32,N:u32, F low-return tags, F*256vreg tags,
F high-return tags. Exact size32+266F+8N. Contiguous nonempty function partition,
per-function count<=511, all branch targets remain global and must stay within
the owning function. Source frontend preserves old HIR bytes for F<=64,N<=511;
otherwise always emits this fully typed pair-capable representation (high0 okay).

## Function-local SSA replay envelope

Magic KRFN0161; 32B header `(magic8,version:u32=1,F:u32,N:u32,hir_bytes:u32,
total_bytes:u32,reserved:u32=0)`. Then F*32B SHA256 digests of each function's
canonical local typed SSA, then the exact KRHIR161 witness. Total32+32F+hir_bytes.
This is a compact canonical SSA replay receipt,not a serialization of every SSA
value/PHI claim. It must be documented as such. The consumer independently
reconstructs,validates and hashes each function; hashes are identity checks,
not authentication or a formal proof. HIR/body/signature corruption must fail
semantic checks even if outer lengths/hashes are adjusted.

Producer: validate entire outer structure,extract each body as local function0,
rebase only branch7/8 immediates after same-function-range checks,copy its own
full type map/signature,install global declaration context,run existing checked
SSA core with cross-function inlining disabled,serialize canonical local SSA,
hash,repeat. Preserve original global callee IDs. Default standalone HIR161 input
emits KRFN0161; standalone replay verifies all digests then lowers each body.
Fused onepass may validate/construct/lower each body directly without receipts.
Existing small typed SSA and R149/R150 formats retain their contracts.

Each body's core state must reset completely between uses. Global program,
declaration pointers,receipt digests and assembled Machine output are outside
that reset. Main argc<=1 applies only to global function0. External callee argc,
argument and low/high return tags come from the globally verified declaration
maps,not local nf1/body0. Each actual body validates its declared returns.

## Machine and downstream

Large typed Machine magic KRMAC161; same directory/record/KRMTYP62 shape as
KRMACH62 but F<=256,N<=65535,each body<=511. Legacy magics retain their old bounds.
Rebase local branch targets by each function's global first; preserve scalar
immediates and global call IDs. Function signatures/register maps come from
validated local Machine sidecars,with one global type table. All definitions,
uses,control flow,calls and types still get native Machine validation.

Machine global instruction/patch/function tables allocate checked linear spans;
retain bounded per-function allocator. Emit one executable with global call
patches. Raise ELF/object/link/CLI capacity coherently so larger correct code is
not rejected at the former16KiB object barrier. Resource failures must stay
checked and output-atomic. Fused syscall adapter must support any new mmap/
munmap/mremap used by stages; unknown calls remain rejected.

## Acceptance

- Baseline failure for a >511-node composed source and real+discrete imports.
- New fast/standalone/file-flow/object-linked paths agree and execute expected
  outputs; deep calls,recursion,late function IDs,mixed integer/f64-bit ops,
  pair returns,loops,branch rebasing and large output objects covered.
- All67 public R160 source math operations can be tested in one composed source
  unit using small test functions,without importing a host numerical library.
- Adversarial new HIR/envelope/Machine lengths,counts,types,cross-function jumps,
  hashes,last-body faults/truncation and output atomicity; late bad body writes
  no published output. Legacy malformed contracts remain fail-closed.
- Retain explicit per-function/wire boundary failures and resource checks.
- Compare small generated code to R160,measure compile/resource scaling,run
  maintained full/runtime regressions,freeze/reconstruct all changed stages,
  fresh independent review,private deterministic R161 delivery.
