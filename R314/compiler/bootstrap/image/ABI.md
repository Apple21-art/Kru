# R2 image input

The R2 builder accepts a literal byte-image bundle on stdin and publishes the requested image with `kru-image.elf --exec DIRECTORY BASENAME`. The fixed format begins with `KRUIMG1\0`, followed by little-endian image/header counts and module descriptors. Released stage bundles have one dense payload whose ELF headers, entry and native instruction bytes are already encoded.

`self.bundle.hex` is the current canonical modular self-link input. Its two self-link generations must reproduce `kru-image.elf` exactly. Normal compiler-stage bundles are pinned in `compiler/pins.sh`; all native runtime objects use `runtime/objects.tsv`.

R2 performs byte-image construction and declared relocation patching, not source compilation or general source-language self-hosting. Full historical module/probe/ABI documentation is preserved under `tools/bootstrap/image/` inside the original archive. The retained seam ledgers in this directory identify machine-byte provenance; tests of the current boot chain are described in `../README.md`.
