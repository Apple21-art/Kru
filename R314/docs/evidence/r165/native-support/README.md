# R165 native bootstrap and runtime support

`compiler/native_driver/support165.S` is handwritten Linux x86-64 assembly. Its
production paths use syscalls and independently pinned first-party native R0/R2
images. No interpreter, coreutils, host C/LLVM or Python is executed.

The development-only `build_support165.py` compiles release pins and the exact
runtime registry SHA into `support165_data.inc`. It also originates R0 literal
chunks for the five compiler stages and resolver, and writes `support165.json`
for package inventory. Those generated chunks must be regenerated after any
pinned compiler/resolver image changes. Runtime never reads a `.sh` pin file.

Both bootstrap commands regenerate R0, compare and SHA-verify it; use that R0 to
materialize R1; self-link the R2 image through two generations; and SHA-verify
and compare each generation to the pinned original. Native CLI proof strictly
parses non-executable `native165.pins`, hashes every CLI chunk, materializes each
with actual R0, concatenates the results, verifies the declared digest and
compares the result byte-for-byte with the running native CLI. The final
comparison avoids a compiled self-hash circularity.

Missing release compiler images are reconstructed with actual R0 chunk execution
and independent actual R2 bundle execution when both witnesses exist, then
compared and checked against the compiled ELF digest. Fused and resolver images
have pinned R0 chunk witnesses. A missing R0 is recovered with the driver's
strict native literal decoder and verified before its first execution. Present
mismatching release images fail with exit 78. Corrupt regular cache images are
replaced atomically; unsafe cache/release entries fail closed.

All 15 runtime objects verify the exact registry, image and bundle SHA; execute
R0 and R2 independently; compare their bytes; verify the published object SHA;
and publish mode 0644. Work directories are private and random. Output files
start at 0600, are chmodded only after complete reconstruction, and are renamed
through checked parent/work directory FDs. Directories, symlinks, multiple-link
outputs and input/output aliases are rejected. Failures retain existing output
bytes. Single-link outputs that are concurrently replaced may report zero links
after lookup; that case remains safe because no existing output inode is opened
writable.

`native_support165.py` runs 34 groups with `PATH=/nonexistent`. The recorded
actual-exec observer run supervised 66 commands / 205 exec attempts, allowed only
ELF files inside the isolated kit, and saw zero denied attempts. Its evidence
covers all runtime objects and aliases, the fixed point and native CLI proof,
all missing release images (including R0), corrupt cache repair, source/registry
pin failures, unsafe paths, failure atomicity and concurrent publication. A
separate 128-invocation / 16-worker publication stress run produced the pinned
science164 object and no leftover work directories.

The current support-only evidence uses a private native harness built from the
same support source and shared driver helpers. Final qualification must rerun
`tests/r165/native_support165.py --cli ./kru --observer
./build/exec-watch165/exec_watch` after the integrated CLI is originated.

## Independent review regressions

The native metadata parser now rejects every NUL in the physical read before
appending its own parse sentinel. Diagnostics use a best-effort direct syscall
write loop after cleanup; a failed diagnostic write never re-enters the error
handler. The new `native_support_errors165.py` test first reproduced accepted
NUL tails and diagnostic recursion SIGSEGV on the previous release CLI. Private
full and image-only candidates then passed 15 groups each, with respectively
79 and 73 observed ELF execs and zero denied attempts. Closed stdout/stderr,
`/dev/full`, verification errors, active-work failure atomicity, and cleanup
are covered. `error-regressions-red.json`, `error-regressions-nul-fixed.json`,
`error-regressions-green.json`, and `error-regressions-image-only-green.json`
record the separate red/green stages. `after-error-fixes.json` records all 34
existing support groups passing again on the private full candidate. The root
release originator must rebuild and qualify the final CLI and pin metadata.
