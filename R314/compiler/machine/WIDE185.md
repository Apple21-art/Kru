# R185 multi-function wide source ABI

- Native scanner: `wide185_module.S` (included by `wide179.S`) scans function signatures ahead of bodies. `main` is ordinal zero; helpers are assigned declaration-order ordinals starting at one.
- Input: `.kru` scalar functions with 0–16 typed parameters (`i32`, `u32`, `i64`, `u64`, and `isize`/`usize` aliases), `ret`, expressions and the existing R183 flow-control subset. The accepted source subset is still narrower than the original compiler.
- Output: unchanged `KRMAC178` (u16 absolute record indices in the directory; 12-byte records) and `KRMTYP78` per-function return/parameter/register tags. Function-local jump targets are rebased to global record indices; calls use function ordinals.
- Arguments are evaluated before adjacent `MOV` staging records; `CALL` is emitted immediately afterward. Each function gets a new local virtual-register namespace, avoiding a global byte-ID ceiling. The backend's existing definite-assignment and call-stage verifier runs before any optimization.
- Workspace: temporary record list at the start of existing `outbuf`, type stream at its +1 MiB offset. Both are copied into `inbuf` after parsing completes; maximum module size is checked before the copy. Function names/signatures require an additional 75,808 B of reserved static metadata.
- Error behavior: unsupported syntax, duplicate names, missing `main`, type/arity mismatch, malformed input and capacity overflow reject before output creation; the R184 driver continues to preserve a preexisting output when a failed wide fallback occurs.
- No Python/C/LLVM/external assembler/linker in the production compiler; test scripts and release origination may use development tools. QEMU CPU-model execution requires a QEMU installation and is not certified by this release.

Run `tests/r185/native_multifunction.sh`, `tests/r184/automatic_wide_fallback.sh`, and the inherited R180–R183 suites. `tests/r185/qemu_multifunction.sh` is an explicit optional CPU-emulation gate.
