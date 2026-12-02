# R162 demand-pack source and evidence overlay

Apply these folders to a copy of the verified R161 Working Kit. This overlay
does not change the compiler or numeric kernels. Prebuilt runtime is under
runtime/pack162; only loader.elf and math162.kpack are needed for operation.
See docs/pack162-README.md, pack162-report.md and pack162-loader.md.

Developer replay (Python standard library and GNU as/ld):

```sh
python3 tools/development/build_pack162.py
python3 tools/development/build_loader162.py
python3 tests/pack162/test_pack.py
python3 tests/pack162/audit_io.py
mkdir -p build/pack162-loader
as --64 -I "$PWD" -o build/pack162-loader/loader.o compiler/pack162/loader.S
ld -o build/pack162-loader/loader.elf build/pack162-loader/loader.o
python3 evidence/r162/pack-review/replay.py
python3 tests/pack162/benchmark.py --trials 51
```

Build commands are offline origination/review only. The normal runtime calls no
Python, assembler, linker, host compiler or C runtime. The 51-trial benchmark
uses warm files and fresh processes; it is not a cold-storage/kernel comparison.
Old timed-wait polling samples and isolated A/B evidence remain included.

R161 baseline archive SHA256:
053645e833caa9433c7fbee34969ea6994f17c73e013a4a65fad6e182df076e5
https://chatgpt.com/library?file_id=libfile_c3dae61d8c648191937b570c4a1a8936&account_id=personal

This is the requested prototype, not a completed broad R162 math release.
Inverse/complex mathematics and scientific-object section support are still
pending after the user's demand-loading priority change.
