# Native runtime APIs

`./kru runtime list` lists all registered native object families, including the R170 additions. `./kru runtime object NAME OUTPUT.o` uses the shared registry in `objects.tsv` to verify the literal images, reconstruct them independently with R0 and R2, compare the outputs, verify the object digest, and publish atomically. The same implementation backs the older `numeric49-object`, `math52-object`, etc. command names. Streaming `./kru numeric` loads its implementation only on demand.

| Family | Scope |
| --- | --- |
| numeric41, numeric42 | Baseline and CPU-dispatched SIMD numerical kernels and streaming CLI |
| numeric43, numeric44, numeric45, numeric48 | Worker, buffer, checked view and broadcasting API generations |
| numeric49 | Half, BF16, FP8 and packed 4-bit conversion/storage APIs |
| math50, math51, math52 | Exact multiword arithmetic and schoolbook/Karatsuba/Toom multiplication generations |
| bigint53 | Signed BigInt storage arithmetic and decimal codecs |
| modword170 | Seven exact u64 modular, division, GCD and integer-square-root kernels (native only) |
| core170 | Five freestanding memory and Linux I/O operations (native only) |

Public symbols and C-compatible declarations live under `include/`. Each family retains its source ledger, literal byte images and development/reference tests. Version numbers identify preserved ABIs and provenance, not several production Kru compiler pipelines. Latest math52 and BigInt53 objects are self-contained. Developer generation/comparison still reads some earlier family sources and outputs, so these files are not unused merely because of their age.

The `.kru` frontend does not yet provide source-level typed arrays, floating-point values or BigInt operations. The compiler and native library APIs are consolidated in one project and command surface; general source-language access to these APIs remains implementation work.

Family READMEs below preserve technical ABI and reproduction notes from their implementation dates. Their earlier source-language status paragraphs are historical; [the current language guide](../docs/LANGUAGE.md) governs the implemented source subset. All object image hashes now live in `runtime/objects.tsv`; old per-family shell object constructors have been replaced.
