# Independent R163 authenticated-pack review

Outcome: no Critical, Important or remaining Minor findings in the reviewed pack core. A missing R163 loader document was initially reported; the owner supplied `docs/pack163-loader.md`, which was then reviewed and accurately describes the version-two proofs, cache boundaries, unconditional compaction, trimming and trust limits. No production files were edited by this review.

Reviewed native loader SHA-256: `76cf85a1c3b9d77bbbc80e8ede4e50b55256442d963d45fe937410f77dae1a8e`.
Reviewed pack SHA-256: `d12d0c2ee91395aed36437eb3332ce65bf1f7837d7f25d02de0d0f4b03c6ee81`.
Full source, producer, catalog, runtime and immutable baseline identities are recorded in `results.json`. A separate clean assemble/link reproduced the shipped loader byte for byte. The producer's final `FUNCTIONS.tsv` addition was inspected and has no effect on pack or loader bytes.

## Independent evidence

`independent_review.py` reads the wire data without importing the producer or trusting its JSON metadata. It reconstructed all 154 leaf commitments and all 39 shared upper proof groups to the embedded root. Every leaf's raw code, relocation sequence, arity and return tags equal the immutable sibling `../Kru-R162-Baseline` pack; the provider ELF is also identical.

For all 130 externally eligible entries, independently traversed allocation order and patched code were assembled into a separately constructed ELF header, program headers and entry shim. Each complete expected file equals both the current R163 emission and the immutable sibling R162 emission. This checks code, closure membership, relocation targets, layout, padding, entry displacement and complete emitted bytes.

A second, independently written originator generated freshly pinned private catalogs. All 39 malformed catalog cases were rejected with exit status 1 and no stdout. Cases include target/count boundaries, maximal relocation positions and counts, overlapping/duplicate/descending slots, offset overflow/alignment/directory overlap, size and code-offset inconsistencies, invalid ABI fields, reserved/padding fields, invalid fixed header fields and exhausted/excess arena budgets. A 256-entry chain plus cycle tests the highest ID, group 63, cached sibling roots and reservation cycle; a two-entry depth-one pack tests the no-upper-path case. Both controls pass.

`io_faults.py` builds a separate native assembly wrapper which alternates synthetic `-EINTR` with actual pread syscalls capped at seven bytes. The six combinations of abs/isqrt/all67 and run/emit exactly match the ordinary native loader, including stderr and output bytes. This is explicit fault injection, not a claim of a ptrace or strace trace.

The existing public 15-test pack suite passed, including every selected leaf's tampering when loaded through all67 and each shared upper path. The producer owner's 43-case freshly pinned fixture suite was independently rerun; this includes 38 malformed rejections, a 60 KB overlapping downward copy with executed recursion/sibling/tail calls, max256 cycle, depth one and proof crossing the next page. Its syscall audit, lifetime fault injections and native smaps observations also passed when independently rerun. Those scripts are supplemental evidence, distinct from the independent raw-wire and private-catalog originator above.

## Security and lifetime reasoning

- Header, count, leaf/depth and shared-table calculations are bounded before allocation. Per-entry offset addition checks carry; relocation count is widened before multiplication, exact code-offset equality is followed by a full-width size limit, and code/proof totals must equal the bounded block size (`loader.S:79`, `:247`, `:261`).
- Each payload is read into private anonymous memory before hashing. Its exact directory entry stays on its recursive stack frame. The permanent arena reservation excludes bottom proof bytes, but every copy fits permanent budget plus at most 64 scratch bytes; the next allocation can overwrite the previous proof only after that proof is finished (`:299`, `:327`).
- Every leaf always receives its payload hash and bottom proof. A tentative group root is usable only after the complete upper proof reaches the embedded publisher root. Later siblings compare their freshly derived group root with that verified commitment; they never inherit payload verification (`:346`, `:378`, `:443`). Root storage is at most 64 times 32 bytes, exactly the 2048-byte new-address array. Valid bits occupy the first 64 bytes and shared proof scratch at most the following 192 bytes of the 512-byte future ELF header. Both lifetimes end before their later uses.
- All fixup slots and target IDs are checked before the authenticated code address is published. State 1 permits reservation cycles, state 2 records completion, and compaction requires every allocated stencil to reach state 2. The 256-entry bound is applied to ID-indexed tables and allocation order (`:454`, `:473`, `:539`).
- Three-pass compaction runs unconditionally for both invocation modes. It assigns every destination, repatches all sources while fixup tables remain intact, then moves in original allocation order. Each compact destination lies no higher than its source, and zero padding stays below the next source. Tail pages are unmapped before the RW-to-RX transition (`:177`, `:539`).
- The clean ELF has separate RX and RW segments and a nonexecutable GNU stack. The native syscall audit observed private anonymous RW allocation, tail unmapping and RX protection, never RWX or file mmap. Native smaps showed 4 KiB RX arenas for abs/isqrt, 48 KiB for all67, and 4 KiB for the proof-page-boundary fixture. The mutable-file fault test replaced on-disk code with INT3 after copying and before hashing; the private authenticated abs still returned 3.5. Truncation during a forced partial payload read rejected cleanly, with no output or SIGBUS.

## Limits

Authentication identifies native code committed by the trusted offline publisher; it is not a sandbox for publisher-supplied code. Numerical correctness is preserved relative to immutable R162 code and metadata, rather than newly proved by this review. Unselected entries and payloads remain deliberately unread and therefore can be corrupt without invalidating an unrelated selected closure. Instrumented native copies establish the fault and syscall observations; ordinary binaries were separately compared for exact outputs and emitted files. No timing or speed claim is made here.

Reproduction from the repository root:

```sh
python3 docs/evidence/r163/review-pack/independent_review.py
python3 docs/evidence/r163/review-pack/io_faults.py
python3 tests/pack163/test_pack.py
python3 tests/pack163/fixtures.py
python3 tests/pack163/audit_io.py
python3 tests/pack163/lifetime.py
python3 tests/pack163/memory.py
```
