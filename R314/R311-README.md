# Kru R311 native compact linker

R311 is a Linux x86-64 working kit. The native Machine emitter can pack an executable's code directly behind its ELF program headers. The native static-PIE linker uses this layout when requested and accepts ordinary readonly mergeable constants and strings from freestanding C objects. The driver pins the linker's binary digest alongside the other twelve executables in the release generation.

```sh
sh tools/development/rebuild_r311.sh
./kru build --compact tests/r310/integer_mix.kru checksum
./checksum
# Expected exit status 19. The program checks a full 32-bit word first.
./kru object tests/r310/integer_mix.kru checksum.o
./kru link --compact linked-checksum checksum.o
cmp checksum linked-checksum
```

Choose a fresh output name for each build or link. Source forms also include `unified-build --compact` and `fast-build --compact`. The intermediate forms are `machine-build --compact` and `fnir-build --compact`. Ordinary build retains its established layout. For source handled by the wide backend, compact build publishes its native ELF layout and reports this on stderr. The unified IR32 route also keeps its normal provenance message.

## Object support

The native linker takes one to eight Linux x86-64 ELF64 ET_REL inputs and emits a static PIE. Readonly PROGBITS marked ALLOC|MERGE can hold fixed-width constants. ALLOC|MERGE|STRINGS can hold terminated strings with one or more bytes per code unit. The linker keeps individual input bytes and addresses distinct. It also accepts literal-only objects that have no symbol table or relocation sections. Section alignment and page-separated executable, readonly and writable segments still apply. PC64 fields store the full 64-bit PC-relative result; PC32 and PLT32 retain their signed range checks.

The object format remains bounded to 32 sections and 512 symbols per input, 32 MiB per object, 64 MiB of initialized image and 128 MiB of address space including zero-fill. General shared libraries, TLS, COMDAT selection, dynamic relocations and an arbitrary system linker command line are outside this release's supported link path. Debug, ownership and floating-point semantics continue to use the existing compiler paths.

## Reproduce the evidence

The binaries run directly on Linux x86-64. The rebuild uses GNU binutils, Perl, Python 3 and standard shell utilities. The new interoperability and benchmark suites require GCC and Clang with GNU binutils. The full regression gate additionally needs qemu-x86_64. Set KRU_BENCH_CLANG, KRU_BENCH_GCC or KRU_QEMU_X86_64 to select installed tools. Benchmark reproduction uses a GNU ld with support for -z nosectionheader. Run from the extracted kit directory.

```sh
python3 tools/development/verify_tree.py
sh tools/development/run_r311_checks.sh --full
python3 benchmarks/r311/compare.py results.json --rounds 31
```

R311-Benchmarks.json contains matched sources, both full-word expectations, exact flags and raw benchmark samples. R311-Regression-Results.json contains fixture-level measurements and counts. R311-Coverage-Matrix.json lists coverage and limits. The source delta applies to the exact published R310 archive. The separate extraction audit covers the distributed ZIP including the native rebuild and full historical regression chain.
