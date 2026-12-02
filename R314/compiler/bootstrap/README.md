# Literal first-party bootstrap

`seed/` holds the pinned R0 byte materializer (`kru-seed.elf` / `.hex`). `image/` holds the pinned R2 modular image builder (`kru-image.elf` / `.hex`) and its canonical `self.bundle.hex` input. These are the only bootstrap tools needed by the current compiler.

`./kru bootstrap` regenerates R0, materializes R2 with the regenerated seed, self-links R2 twice, and compares every generation byte-for-byte with the pinned original. Current frontend/SSA/machine/object/link stages are then reconstructed and verified against `compiler/pins.sh`. `native-bootstrap` verifies/reuses valid current cache entries and reconstructs missing or damaged entries.

R3's early expression compiler and other retired source pipelines are no longer dependencies of current compilation. They remain in the unmodified original snapshot under `archive/`.

The command wrapper verifies supplied bootstrap bytes on each CLI invocation, verifies stages/bundles, and shares successful verification only within that invocation. A new process always rechecks. It never treats a file timestamp as integrity proof. The kernel executes first-party native bytes; Bash/coreutils orchestrate input/output and atomic publication.

These images are not evidence of Kru-source self-hosting. Historic byte-authoring ledgers, ABI notes and bootstrap qualification fixtures are preserved in the original snapshot. Current end-to-end qualification is `tests/unified37/no_host_tools.sh`, including cold reconstruction, spaces in installation paths and all native runtime object families.

R60 can verify all fourteen warm production/bootstrap/cache artifacts in one `sha256sum` process, using fixed relative manifest paths. Successful checks populate only that command's local verified map. Missing or corrupt caches fall back to independent stage reconstruction/verification; no mtime or previous-command verification is trusted.
