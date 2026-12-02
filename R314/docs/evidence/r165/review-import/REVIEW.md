# Independent R165 import review

Result: no correctness or security regression found in the reviewed import changes.
Review completed against the 2108-byte helper with SHA-256
`486c3bebc5990add22736b823594fe660d8b4974b17ea372989015be3192b7d2`.
No production source or executable was edited by this review.

Scope: `compiler/modules165/tail.S`, its ELF layout and offline builder,
`compiler/modules165/pins.sh`, the shipped helper, and the R165 diff in
`tools/modules/resolve.sh`. The supplied specification and implementation plan
were read. The import resolver was compared with the exact R164 baseline resolver
using identical current fixture inputs and modules. This is an import review; it
does not qualify numerical code or make latency or throughput claims.

## Source assessment

- The Bash resolver retains import parsing, aliases, file/module selection,
  depth-first order, deduplication, namespace diagnostics, and final output cap.
  Native eligibility failure returns 2 without bytes; the original lowering path
  then handles the entire selected region. A native fatal error returns 3 and
  removes the redirected output, including already emitted module/prefix bytes.
- The native reader uses `openat` with `O_NOFOLLOW|O_NONBLOCK`, rejects nonregular
  descriptors with `fstat`, copies reads into private anonymous storage, retries
  interrupted reads/writes, and handles failed writes with exit 3 after ignoring
  SIGPIPE. The source cap, expanded-output cap, and LF sentinel fit the mapping.
- Full selected-tail validation precedes all writes. Alias boundaries exclude
  letters, digits, underscore, and colon. Each namespace pass and optional direct
  call pass scans its input once; later aliases see the output of earlier aliases.
  Both scratch-buffer choices work when the initial tail starts inside buffer 1.
- Comments retain alias and dotted-call spelling. Dotted calls, imports,
  `self::`, unqualified library declarations, and alias-sensitive declaration
  namespaces fall back conservatively. Bare field access remains unchanged.
- The new helper is optional when absent and checked when selected and present.
  Present-but-unsafe/corrupt helper or pin causes fatal resolution, and its digest
  is computed once per resolution. The previous 1115-byte R163 image is identical
  to the R164 baseline copy.
- Independent assembly/link/truncation reproduced every byte of the shipped
  helper. ELF headers have one RX load segment and an RW GNU stack, with no
  interpreter or dynamic segment. A blocked-output `/proc/PID/maps` observation
  confirmed 33,562,624 bytes of anonymous RW mapping for two alias scratch maps,
  with no anonymous WX mapping. This is virtual address space, not an RSS claim.

## Independent tests

Run `python3 docs/evidence/r165/review-import/adversarial_review.py`.
Recorded result: `adversarial_review.json`, PASS, seed 5723.

| Category | Checks | Coverage |
| --- | ---: | --- |
| Native contract | 218 | Seeded alias boundaries, non-ASCII delimiters, direct whitespace, comments, sequential alias expansions, both scratch maps, interior tails, field access, namespace declarations, NULs and offsets, exact/over 16 MiB source and expansion caps, 256/257 aliases |
| Invalid arguments | 10 | Skip syntax/range and unsupported kinds |
| Native I/O | 8 | Missing path, symlink, FIFO, directory, device, `/dev/full`, closed pipe, actual partial pipe output followed by close |
| Concurrent source mutation | 30 | Repeated truncation/write while reading; no signal crashes or output on fallback/fatal |
| Resolver R164 parity | 69 | Large selected tails, aliases, direct calls, fields, comments, interleaved imports, alias conflicts, before/after source edits, declaration namespace changes after alias lowering |
| Helper integrity | 10 | Missing, valid, corrupt, symlink, non-executable, directory, invalid/symlink pin, fatal helper after partial stdout, one digest across several selected tail attempts |
| Structure/reproduction | 4 | Exact reconstruction, ELF flags, R163 identity, actual anonymous mapping permissions |

Maintained suites were also independently rerun, with stdout recorded here:

- `maintained-import-tail.json`: PASS, 11 positive cases, 8 fallbacks, 3 I/O cases.
- `maintained-imports.json`: PASS, 48 R164 parity cases and 5 integrity cases.
- `maintained-r163-modules.json`: PASS, 80 standard modules, 160 seeded cases,
  13 integration cases, 9 integrity cases, and 18 direct checks.

## Limits

Concurrent edits across separate resolver opens do not provide an atomic source
snapshot. The mutation tests establish safe owned-byte reads and absence of stale
cross-invocation results; they do not claim that a concurrent writer's whole
project is snapshotted consistently. Hash-then-exec follows the existing trusted
first-party helper model and does not protect against a hostile writer modifying
the checkout between verification and execution. No new guarantee in either area
is claimed. Runtime syscall tracing was unavailable because ptrace is disabled;
source inspection, ELF inspection, and live mapping inspection were used.
