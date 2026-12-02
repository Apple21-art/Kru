# Kru - R314

Kru is a systems programming language I've been making from scratch. It started as a personal project to see how far I could get with my own language and compiler, and I've been working toward a compiler that can eventually build itself.

The last public release was an older October snapshot. R314 is the current development revision I'm making available here. It is still an alpha, and I don't consider it production-ready.

## What's different?

The old public compiler was written in C and had a separate direct x86-64 code-generation path. R314 has a much larger native compiler toolchain, with its own assembly frontend, strict CFG/SSA backend, mature direct IR32 compiler, ELF emission, and pinned standard library. Ordinary compilation with the portable package doesn't need GCC, LLVM or an external linker.

One of the main things I wanted to get working in this revision was fixed-size arrays. Kru can now construct, copy, pass and modify arrays of 1–16 native 32-bit or 64-bit integers. Runtime indexing is checked, so going out of bounds produces a diagnostic and exits with status 101. R314 also supports newline-terminated statements in the wide frontend and adds streaming Adler-32 and checksum combination to the library, which now has 93 importable modules.

The native seed/image bootstrap is working again. That is not the same thing as full self-hosting. Ten historical stage4 functions now execute, but complete stage4 and stage5 still do not compile. There is still quite a bit left to do.

## Try it

Download `Kru-R314-Portable-Linux-x86_64.tar.gz` from [Releases](https://github.com/Apple21-art/Kru/releases) or use the full working kit in this repository. Linux x86-64 is the supported target; on Windows, use WSL2 with an x86-64 Linux installation. Keep the extracted files together.

```sh
# From a clone of this repository:
cd R314
./kru version
./kru cfg-native tests/r314/stage4_arrays.kru /tmp/kru-array-demo
/tmp/kru-array-demo
echo $?  # 19 on success
```

Choose a fresh output filename each time. To develop the compiler, use the full kit and read [R314's documentation](R314/R314-README.md).

## Source and documentation

- [Compiler sources](R314/compiler/) — native compiler implementation and bootstrap inputs.
- [Standard library](R314/stdlib/) — Kru modules, including the new Adler-32 module.
- [Runtime](R314/runtime/) and [headers](R314/include/).
- [Tests](R314/tests/), [examples](R314/examples/) and [development tools](R314/tools/).
- [Engineering report](docs/R314-Engineering-Report.md) — measurements, implementation details and known limitations.
- [Release notes](RELEASE.md) — what's changed, what was verified and what isn't finished.

The original R314 working kit is preserved under `R314/` so its internal paths, hashes and symbolic links remain intact. The older public snapshots are still in Git history and their original releases.

## Performance and status

Kru is not faster than every compiler. On the R314 array benchmark, the native compiler compiled in 0.60–0.84 ms, while GCC and Clang compiled in roughly 30 and 63 ms respectively. GCC and Clang generated much faster executables for that test. These are results from one benchmark on one machine, not general performance claims.

Kru is still an experimental language. Please don't use it where correctness, security or reliability is critical. The project retains its existing MIT license.
