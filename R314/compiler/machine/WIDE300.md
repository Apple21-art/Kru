# R300 — phased operand reuse

The scalar assembly SSA allocator now distinguishes instruction reads at
`2*record+1` from ordinary result writes at `2*record+2`. Block entry/PHI and
live-out boundaries retain their established positions. Conservative interval
hulls, CFG live sets, real PHI-edge uses, the eight-register persistent bank,
farthest-end spilling and parallel-copy scheduling remain in force.

A result may occupy a dying input's register or spill home after that input's
read phase. The allocator prefers an expired LHS register for eligible ALU
instructions, never a live register. Its preference is bounded constant work
per allocated interval. Other free registers are still valid choices.

`wide300_operand_reuse.S` prepares the physical two-address target. If it
overlaps a distinct RHS, commutative add/multiply/AND/OR/XOR swap logical operands.
For subtraction and shifts, RCX preserves the RHS before the LHS load. Variable
shifts consume that saved count, retaining the range check/trap. Same-root
operands need no preservation. Compare emission clears the saved-RHS state;
comparison results are written only after operands are consumed. Scratch RCX
is outside the persistent bank. Stack results are stored after all reads.

KREG295 audit output is **version 3**, retaining the 44-byte header and 20-byte
rows. Its endpoints use the phased convention. The independent host verifier
reads v1/v2 with simultaneous endpoints and v3 with phased endpoints, derives
live sets and endpoint hulls itself, and checks before/after interference plus
location interval conflicts. Older readers must reject v3. Canonical KSSA294
and KLOP297 output formats and loop selection are unchanged.

Inherited tests that required identical scalar ELF bytes now compare canonical
SSA and retain full-state execution against frozen compilers. R300 deliberately
changes allocation and code bytes, including loops whose summarization was
declined. Overflow cases that can be nonterminating retain independent proof
of rejection and canonical-SSA parity; they are not executed. The mature
compiler's byte-parity gate remains unchanged.

The changed domain remains one zero-argument integer function, 1,024 ordinary
records, 256 variables/blocks, i32/u32/i64/u64 operations. This is not general
call-aware allocation, ownership/aggregate ABI parity, FP/XMM allocation or
full-language replacement. Ordinary/unified mature commands remain available.
Full v1, native self-hosting and legacy retirement remain blocked.

New tests execute all result bits, keep live inputs across destructive updates,
force LHS/RHS/same-root overlap, cover all ALU/shift classes, both widths and
signedness, GPR/spill paths, invalid shift traps, EOF and ordered byte output.
V1/v2 frozen audit controls and forged conflicts/version downgrades exercise
the verifier. Five QEMU models compile directly through the guest backend and
run the resulting overlap kernels. This is emulated scalar compatibility,
not physical performance or all-language compatibility.
