# Kru R272: bounded source pair adapter and release integrity

R272 is an incremental safety-hardening release. It is **not** finished Kru v1.
The native assembly compiler continues to use direct, independently verified
IR32 for source-level two-field nominal returns in `wide-native`. The separate
`ssa-wide-native` HIR/SSA pipeline cannot represent multi-value results and
remains an explicit blocker; no legacy fallback was added.

## Verified record partition invariant

The R271 source adapter already checked the KRMAC178 magic, function count,
record total, type-table bounds, string trailer, and type sentinel. R272 adds
an independent partition check of the compiler's own `ws185_first[]` and
`ws185_count[]` metadata, **before** installing first/end record ranges:

1. The first function starts at record zero.
2. For each function, `first[i] == sum(count[0..i-1])`.
3. Every `count[i]` is positive; cumulative sums cannot wrap.
4. Every cumulative end is `<= nr`.
5. The last cumulative end equals the packet's `nr`.

These checks protect the adapter against corrupted internal directory state;
the independent direct IR32 verifier remains the ultimate authority for
opcode typing, definite assignment, return/capture consistency and safe
native code emission. The test-only assembler flags
`R272_TEST_DIRECTORY_{GAP,OVERLAP,EMPTY,OVERRUN,TAIL}` deliberately corrupt the
source directory and prove rejection with no published ELF. Production builds
never define these symbols.

## Native release transaction

`sh tools/development/rebuild_r272.sh` assembles the candidate compiler and
public native CLI in a temporary directory, **temporarily stages the candidate
backend SHA-256 pin before assembling the CLI**, restores the live pin, then
runs a scalar executable and a two-field nominal-return executable using the
candidate images. It stages the CLI's deterministic seed-hex chunks and all
resource metadata before touching installed executables. On an ordinary
publication failure, the installed pair, binary pin, seed metadata and
resource metadata are restored. The test script injects failures before
publication, after backend installation, and after metadata publication.

There is no general multi-file atomic rename guarantee across independent
filesystem objects, and abrupt power loss or SIGKILL is outside this
rollback test. This is release safety, not a change to generated code.

## Portability and unresolved work

The change introduces no optional ISA requirement. Existing baseline
x86-64, CPU-adaptive POPCNT/BMI, ERMS, AVX2 and AVX-512 guarded bulk code
paths are preserved. This is **not** proof of compatibility on every x86 CPU,
OS or QEMU environment. Source indices and HIR/SSA multi-value results,
three-or-more field returns, full SysV/FFI aggregate ABI, ownership unwind,
physical register spilling, DWARF parity, generalized vectorization, and
native self-hosting remain incomplete. Do not retire the mature backend.
