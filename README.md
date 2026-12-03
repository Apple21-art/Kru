# Kru - R314

Kru is a systems programming language I've been making from scratch. It started as a personal project to see how far I could get with my own language and compiler, and I've been working toward a compiler that can eventually build itself.

This is **v0.4.0-alpha.1 (R314)**. The compiler itself hasn't changed since the R314 prerelease; I cleaned up the distribution so people can actually use Kru without downloading my entire development workspace. It is still an alpha.

## What changed since the October release?

The old public version used C to build the compiler. R314 has a native assembly frontend, strict CFG/SSA backend, mature direct IR32 compiler, ELF emission and a pinned library with 93 importable modules. Ordinary compilation doesn't need GCC, LLVM, an assembler or an external linker.

R314 adds fixed arrays of 1–16 i32, u32, i64 or u64 elements, checked runtime indexing, newline-terminated statements in the wide frontend and streaming Adler-32. The seed/image bootstrap works again, but full native self-hosting is not finished.

## Try it

Download the portable Linux x86-64 archive from [Releases](https://github.com/Apple21-art/Kru/releases), or clone this repository in Linux or WSL2. Keep the SDK files together.

```sh
cd sdk
./kru version
./kru build examples/hello.kru /tmp/kru-hello
/tmp/kru-hello
./kru cfg-native examples/arrays.kru /tmp/kru-arrays
/tmp/kru-arrays
echo $? # 19 on success
sha256sum -c SHA256SUMS
```

For a release download, extract the tar.gz and use `cd Kru-R314` instead. Choose fresh output filenames.

## What's here?

- [SDK](sdk/) — the complete, unchanged portable compiler and its companions.
- [Standard library](sdk/stdlib/), [runtime](sdk/runtime/), [headers](sdk/include/) and [examples](sdk/examples/).
- [Implementation sources](source/) — compiler and runtime source reference, without my development workspace. It is not a standalone compiler rebuild kit.
- [Engineering report](docs/Kru-R314-Engineering-Report.md) and [release notes](RELEASE.md). [Small revision](USER-MANUAL.md) is now out incase someone wishes to learn how to utilize this experimental version.

No historical generations, full development archive or intermediate build trees are part of this distribution. The internal compiler version is still R314. The historical image bootstrap can be reproduced using `./kru native-bootstrap` in a writable SDK directory; a complete source bootstrap is still unfinished.

Kru remains experimental. The project retains its MIT license.
