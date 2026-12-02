# Kru Demand Pack R162 — prototype

Linux x86-64. Only loader.elf and math162.kpack are needed at runtime: 116,840
bytes combined. This is a precompiled function catalog for Kru mathematics.
FUNCTIONS.tsv lists the 67 public APIs and numeric IDs; all-67 test entry is 1.

```sh
chmod +x loader.elf
./loader.elf --emit math162.kpack 1 > math-demo
chmod +x math-demo
./math-demo
# Exit 0 means all 67 mathematical result checks passed.

./loader.elf math162.kpack 68 18446744073709551615 | od -An -tu8
# Exact unsigned isqrt(UINT64_MAX): 4294967295
```

Direct mode takes unsigned decimal arguments and writes an eight-byte little-endian
RAX value. Floating values use the existing explicit u64 binary64 encodings.
All-67 entry 1 takes no arguments and writes eight zero bytes. Emit mode accepts
0/1-argument program entries; its process shim passes Linux argc to the entry.
Use direct mode for scalar numeric inputs. External pair/SSE values and >6 args
are outside this prototype's direct interface. Public numerical domains/sentinels
remain the existing R160/R161 contracts; helper functions are not public APIs.

The catalog/header root is embedded in this loader. Only selected entries,
function bytes, proof paths and statically referenced callee dependencies are
fetched and validated. This version loads a selected static dependency closure;
it does not defer each conditional callee until its first dynamic invocation.
Code is copied into private non-executable memory; it becomes RX after validation.
No RWX or executing file-backed mapping. Merkle authentication identifies trusted
publisher code, not a sandbox or numerical correctness proof. Verify the supplied
SHA256SUMS when installing from the trusted distribution; do not replace the loader
with an untrusted binary and expect its embedded root to remain trustworthy.

Normal use requires no host compiler, assembler, linker, Python, C runtime, network
or dynamic loader. The first-party loader is assembly, as are Kru's current native
compiler/bootstrap stages. It is not falsely labeled a .kru-source loader: source
file-mapping primitives and ordinary source-import integration remain future work.
The math stencils are compiled from actual .kru source.

The measured 1.31 ms median / 1.89 ms p95 emit result used 51 fresh-process,
warm-filesystem samples on AMD EPYC 9V74. Source build was 133.5 ms; offline
compilation is amortized. This is not a cold-storage, general source-compile,
GMP/NumPy-kernel speedup, or guarantee for every host. See the report/evidence.

To regenerate: apply the Source-and-Evidence overlay to the verified R161 Working
Kit, then run tools/development/build_pack162.py and build_loader162.py using
Python3 and GNU as/ld as development-only originators. Never run that toolchain
as part of the hot load path. The source/evidence archive includes the exact format,
primary references, regression harness, independent review and all raw timing data.
