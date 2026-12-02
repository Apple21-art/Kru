# R165 progress — docs/superpowers/plans/2026-11-10-speed165.md

Baseline: full R164 archive c103091c3dbdf4277076e373b9b37e598054350c9e6a30d6fc5dafdf3ad1ac42 verified (CRC, full SHA manifest, modes).
Isolation: Kru-R164-Baseline immutable; Kru-R165 candidate. No Git repository.
Ruling: execute without reconfirmation per user's continuing delegated scope.
Pre-flight: imports owns module/CLI files; complex owns source math/Machine;
QR owns science164 object/header/builder. Root owns shared pins/registry/freezing.
All numerical timings deferred until independent implementation tests finish.


Implemented/imports: 2108-byte native checked tail lowerer (alias triples,
namespace/direct-call order, plain fields, full validation before stdout), optional
missing fallback, fatal selected-helper integrity checks; existing R163 helper
untouched. New parity/integrity tests RED→GREEN, inherited modules and fields pass.
Complex/codegen owner complete: exact source normalization/split/scalbn and direct
SSE2 GPR/spill operands, existing numerical profile retained, extensive differential
and full-MXCSR tests. QR owner complete: four-column SSE2 compensated updates and
pointer walks/finite scans/identity-work omission; 431 bit-identical matrices and
additional bounds/high-precision/ABI evidence. Independent reviews in progress.
All five stage ledgers now reproduce final pins; actual runtime QR image emitted
and hash verified. Current pack regenerated from released compiler twice gate
still pending; R164 format remains ABI version3, current pack 87792B/162stencils.
Development Clang limitation resolved by rehydrating libLLVM into /tmp/kru-dev160;
Clang18.1.3 --version now works. Full two-compiler qualification runs in full suite.
Broad 123-group run started on final production sources; no timings concurrent.

Independent importer review passed: 218 native contract, 69 exact-R164 resolver
parity, 10 invalid argv, eight I/O including partial broken pipe, 30 mutable-file
reads, 10 integrity/cleanup/hash-once, four reproduction/mapping checks. Current
helper is 2108B/486c3beb... . New helper reserves two ~16MiB anonymous RW maps
when aliases require rewriting; resident pages touched only for actual input and
output, no executable writable mapping. No whole-source cache is introduced.
Ruling: retain bounded scratch reservation in this release; report address-space
reservation separately from resident RAM rather than hiding it as a RAM saving.
