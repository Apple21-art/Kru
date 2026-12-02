# Independent native CLI review

Scope: native command dispatch, stage descriptors, standalone flags, input/output
identity, source/import scanner boundaries, bootstrap self-proof framing, runtime
publication, numeric publication, and the compile-time image-only profile.
Production source was reviewed without modifying it. The review compares the
R165 implementation with `Kru-R164-Baseline` and independently exercises actual
exec attempts through `tests/r165/exec_watch.py` (Linux seccomp notifications),
with `PATH=/nonexistent`.

`probe.py` is a developer-only adversarial fixture. Its C helper only closes
standard descriptors before executing the CLI; its compilation happens outside
the observed production command. The helper and every production descendant
must be an allowed native ELF. Temporary test installations are exact copies of
the shipped support manifest and self-proof chunks/pins, including an
installation directory containing spaces and a newline.

## Findings on the initial candidate

The initial driver was 33,432 bytes, SHA256
`9e6f357b38e711d40d047aef778e6ed613f11d146f555ab3940735e15b8f0a65`.
`red-results.json` preserves the initial independently reproduced failures.

1. **Self-proof metadata accepted a NUL tail.** Appending
   `b'\0not-data\n'` to otherwise valid `native165.pins` let `bootstrap`
   succeed. `support_self_proof` treated the first NUL after a complete record
   as EOF, so physical trailing bytes escaped strict data framing. Ordinary
   shell-like garbage and truncated digests correctly failed with status 78.
   This did not produce a shell execution or bypass the final reconstructed
   CLI byte comparison.
2. **Failed diagnostics could recurse into a segmentation fault.**
   `runtime invalid` with stderr closed returned 139 instead of its argument
   error status 2. `bootstrap` with stdout and stderr closed also returned
   139. `support_write_all` jumped to `support_fail78` on a failed write, whose
   error handler called `support_write_all` again on the same failed stderr.
3. **Numeric temporary names discarded the random nonce.** In
   `driver75.S`, loading `nonce` before calling `strlen` meant the formatter
   encoded pathname length from RAX. A pre-existing predicted temporary
   basename deterministically prevented a valid numeric command from running
   (status 3, only the CLI exec observed). The file remained intact because
   `O_EXCL` worked. This also undermined concurrent numeric publication.

All three findings were reported to the coordinating agent for fixes by the
source owners. `results.json` and per-command `*.exec.json` are refreshed by the
final verification run.

## Independent passing coverage

The initial run observed 41 commands and 146 exec attempts. Every exec was an
allowed native ELF and no exec was denied. The following controls passed:

- Leading, trailing, body, and comment NUL in plain source rejected atomically;
  imported root/module NUL rejected by the native resolver. The scanner fast
  path therefore did not admit NUL that the resolver rejects.
- Imports split across 8192-byte scanner reads, including token and whitespace
  seams, and all supported C whitespace before/after `use`.
- Paths containing spaces, newlines, semicolons, and literal command
  substitution characters stayed literal.
- Root source larger than 16 MiB rejected before any stage exec.
- Truncated HIR, SSA, Machine IR, and object input preserved existing output.
- Native compilation passed with stdin, stdout, stderr, and combinations closed.
- Bootstrap worked from the unusual installation path and with stdin closed;
  ordinary malformed self metadata failed closed.
- Image-only profile compiled with only required ELF images and no source
  witnesses; a missing fused image failed 78 while preserving existing output.
- No `.kru-native-*`, `.kru-tmp-*`, or ephemeral run output remained.

Static review confirmed production dispatch has no Bash fallback; developer
commands are explicit and isolated; native descriptors pin resolver/stages;
standalone stage flags are supplied in argv; framed linking caps inputs at
eight; bootstrap checks R0/R1/R2/R3 and reconstructs its CLI from external
strict data pins plus a final byte comparison, avoiding an embedded self hash.
The coordinator's maintained support/security suites cover all 15 runtime
objects, all missing release image recovery, and eight-object/concurrent
publication. This focused review does not substitute for those broader gates.
