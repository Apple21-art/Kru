#!/bin/sh
# R273 cross-generation publication guard: every historical rebuild entrypoint
# uses the same advisory writer lock as rebuild_r273.sh. Keep the descriptor
# open for the entire build, including child driver builders and test suites.
_kru_build_tree=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
exec 9>"$_kru_build_tree/.kru-build.lock"
if ! flock -n 9; then
    echo 'kru: another native rebuild is already active' >&2
    exit 75
fi
# Once the R274 versioned-root migration is enabled, historical publishers
# are prevented from overwriting its stable launch symlinks.
if [ -L "$_kru_build_tree/kru" ] || [ -L "$_kru_build_tree/kru-wide180" ]; then
    echo 'kru: versioned-root installation; use rebuild_r274.sh' >&2
    exit 75
fi
unset _kru_build_tree
# R226 native x86-64 compiler rebuild: SSA dominance/provenance/identity.
# Production stages use assembly and Linux syscalls. GNU as/ld are only
# developer/bootstrap tools; testing may use independent development oracles.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -I "$ROOT" -o "$T/kru-wide.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/kru-wide180" "$T/kru-wide.o"
install -m 755 "$T/kru-wide180" kru-wide180
sha256sum kru-wide180 | perl -ne 'print pack("H*", (split)[0])' > compiler/machine/wide180.sha256
[ "$(wc -c < compiler/machine/wide180.sha256)" -eq 32 ]
sh tools/development/build_native_driver180.sh
sh tests/r226/native_ssa_semantic_proof.sh
sh tests/r226/native_ssa_identity_codegen.sh
sh tests/r226/native_ssa_fault_injection.sh
sh tests/r225/native_effect_ssa.sh
sh tests/r225/native_effect_fault_injection.sh
sh tests/r224/native_ssa_codegen.sh
sh tests/r222/native_ir_pipeline.sh
sh tests/r222/native_stack_probes.sh
sh tests/r180/check_baseline_isa.sh
./kru bootstrap
printf 'R226 native SSA proofs, PHI identities, ABI baseline and bootstrap passed\n'
