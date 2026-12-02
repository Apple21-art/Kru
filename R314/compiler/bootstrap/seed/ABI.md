# R0 literal byte materializer

`kru-seed.hex` contains the original literal Linux x86-64 ELF image; `kru-seed.elf` is the pinned executable. The seed reads hexadecimal input on stdin and publishes an output image with `kru-seed.elf --exec DIRECTORY BASENAME`. The compiler wrapper checks the seed's fixed SHA-256 before execution and verifies regenerated R0/R2 generations.

The current toolchain uses R0 to regenerate the seed and independently reconstruct runtime object images. Native compiler stages are reconstructed using R2 and verified against `compiler/pins.sh`. Failed reconstruction does not replace a user's final output.

The original snapshot preserves the complete instruction/ABI ledgers and qualification probes under `tools/bootstrap/seed/`. The current command-level tests cover cold reconstruction, cache damage, bundle integrity, unsafe output paths and fail-atomic publication; they do not establish a complete native sanitizer proof.
