# Kru R314 portable Linux x86-64 compiler

Extract the directory on Linux x86-64 and keep the executables, modules and runtime files together. You can use the extracted directory directly.

```sh
cd Kru-R314
./kru version
./kru build examples/hello.kru hello
./hello
./kru cfg-native examples/arrays.kru arrays
./arrays
./kru build --speed examples/adler.kru adler
./adler
sha256sum -c SHA256SUMS
```

Hello prints a greeting. The array and Adler-32 checks exit 19 on success. Choose fresh filenames for compiled outputs. Ordinary compilation uses the packaged native programs. The distribution contains 93 importable Kru modules, the native runtime objects and math packs, public C headers, library documentation and samples.

Use `cfg-native` for the strict array compiler or `wide-native` for mature native lowering. `unified-build` selects an available route. Fixed arrays support 1–16 i32, u32, i64 or u64 elements, value copies, mutation, length and checked indexing. Access outside the array at runtime exits 101.

`./kru native-bootstrap` rebuilds the historical seed fixed point and checks the installed driver image. It needs a writable installation directory for its private cache. This proves the packaged seed/image path. Stage4, stage5 and rebuilding the entire compiler from Kru language source remain open.

The full working kit includes the compiler assembly sources, development tooling, historical releases, test suites and engineering records. Use that kit for compiler development and the full regression and tree-verification commands.
