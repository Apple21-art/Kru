# R289 Experimental Native Source-CFG to Machine Compiler

Rebuild both native development binaries:

```sh
sh tools/experimental/r289/rebuild.sh
```

Compile and run a real Kru program containing a **single** supported `if`/`else` or one-arm `if`:

```sh
sh tools/experimental/r289/build_source.sh tests/r289/branch_true.kru /tmp/r289-true.elf
/tmp/r289-true.elf | od -An -tu8
# Expected: 7
```

Run offline differential, fuzz, machine-code and publication safety tests:

```sh
sh tools/experimental/r289/run_regressions.sh
python3 tools/development/verify_tree.py
```

The source compiler is native assembly. Python is used only in testing/benchmark scripts. The `KCFG284!` v2 Machine protocol remains unchanged from R287. This opt-in tool does not modify the production `kru build` path. Source conditions must be proven from pure, constant-initialized entry instructions; arbitrary runtime-dependent branches, nested CFGs, functions/calls, effects and ownership reject with exit 64 and no output.

The new compact ELF emitter changes only the ELF text offset 4096→256 and retains R287-generated instruction bytes/branch relocations. The helper rebuild is locked and smoke-gated. Both independent KCFG-v2-compatible binaries are installed with atomic individual renames rather than an atomic cross-tool generation selection.
