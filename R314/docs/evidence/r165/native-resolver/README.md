# Complete native R165 import resolver

The production resolver is `compiler/prebuilt/kru-resolver165.elf`, originated
from handwritten `compiler/resolver165/resolve.S`. It has no fallback, dynamic
loader, interpreter, subprocess execution, host compiler, or language runtime.
Its interface is:

```
compiler/prebuilt/kru-resolver165.elf INSTALL_ROOT INPUT.kru
```

Success returns status 0 and the complete resolved source on stdout. Syntax,
cycles, and the published source/output/module limits return 2. I/O and unsafe
or unavailable paths return 3. The caller can stage stdout in its own memfd;
the resolver itself also finishes all resolution before its first stdout write.

The frozen image is 12,460 bytes, SHA-256
`f6f14063cc9443edbd0f6a8dd296dd96b1ff150fd15645557b2e3e23a9b7fe90`.
`image.json` records independent developer re-origination and exact byte equality.
`tools/development/build_resolver165.py` is a developer-only `as`/`ld` originator.
Production image checking and missing-image reconstruction belong to the native
driver/support descriptor; the resolver never invokes the originator.

## Semantics and implementation

Local libraries, `std::`, implicit `math`, legacy `kru::`, and project
`community::` imports use their established roots. `src/main.kru` uses a sibling
`libs/` project layout. Module lookup selects a direct `.kru` file, `mod.kru`,
`lib.kru`, or the immediate `.kru` children of a directory. File/folder-root
ambiguity fails. Directory filenames sort by unsigned byte order; hidden files
are omitted, and invalid child stems fail. Directory records count toward the
256-module limit, including the root source. Active and completed records
distinguish cycles from duplicate imports; imports emit in depth-first order.

Each source has an isolated ordered alias table. An alias can shorten later
nested imports, replace whole-root namespace references, or call a module's
single declared function directly. Complete dotted call chains lower to `::`;
ordinary field access stays intact. Root declarations retain their names, local
library declarations gain their namespace, and foreign namespace declarations
fail. Alias/declaration conflicts and reserved aliases fail. Ordinary rewrites
exclude comments. Local-library `self::` substitution deliberately retains the
frozen resolver's textual behavior in comments.

Import-free roots preserve their bytes exactly, including missing final LF.
Resolved line processing retains CR, tabs, comments, and adds LF as the frozen
resolver does. NUL is rejected in every source. Every source and the complete
output are limited to 16 MiB. Kernel pathname length failures are checked;
there are no additional alias, line-length, or directory-child-count limits.

Each selected regular source is read once into private anonymous memory.
Metadata checks detect mutation overlapping the read. Alias inspection and
lowering consume that same snapshot. No cross-invocation cache exists. Anonymous
reservations use `MAP_NORESERVE`; source mappings are bounded by 256 modules and
16 MiB each, and physical pages are touched according to actual source bytes.
Source descriptors are closed after reading. Library traversal opens every
component with `O_NOFOLLOW` through directory descriptors and checks its type.
Source files use nonblocking opens so a FIFO cannot hang the compiler. Root
inputs reject a final symlink. Code is RX, data/scratch are RW, and the stack is
non-executable.

## Verification

`native_resolver.json` records 48 structural/parity/security checks.
`native_resolver_fuzz.json` records every current standard-library file (84) and
400 deterministic scanner/alias cases compared with immutable R164's resolver.
The Bash oracle is confined to developer tests. Native runs use
`PATH=/nonexistent`.

`native_resolver_bounds.json` records 90 additional controls, including exact
16 MiB acceptance and overflow rejection, newline expansion, long paths, root
symlinks, unrelated import-free layout entries, 40 atomic-replacement and 40
in-place-mutation interleavings, broken pipes, and actual execution supervision.
The structural suite separately accepts 256 resolved records and rejects 257
with empty stdout. `exec.json` comes from the independent seccomp observer: one
execution event, the resolver image itself, and zero denied launches.

`red-green.json` captures two reproduced pre-fix branches and final-image results:
a bare `use` line followed by a dotted call must preserve import-free bytes, and
an unrelated extensionless regular file must not shadow `pkg.kru`. These controls
were re-originated as private developer assembly images; production was not
modified to run the negative controls.

Intentional robustness requirements beyond incidental shell behavior are NUL
rejection, explicit per-source caps, nonregular-source rejection, checked unsafe
potential module roots, per-file private snapshots, and explicit I/O/path status
3 rather than the shell resolver's nested-error status folding. No valid-source
lowering differences were observed in the parity corpus.
