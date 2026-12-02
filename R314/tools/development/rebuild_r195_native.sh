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
# R195 assembly-native backend and hash-pinned public CLI rebuild.
# The GNU assembler, linker and Perl SHA256 bytes are DEVELOPMENT tools only.
# Compiling a Kru program with ./kru or ./kru-wide180 uses no host compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -I "$ROOT" -o "$T/wide.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/kru-wide180" "$T/wide.o"
install -m 755 "$T/kru-wide180" kru-wide180
sha256sum kru-wide180 | perl -ne 'print pack("H*", (split)[0])' >compiler/machine/wide180.sha256
[ "$(wc -c <compiler/machine/wide180.sha256)" -eq 32 ]
sh tools/development/build_native_driver180.sh
sh tests/r194/native_stack_coloring.sh
sh tests/r195/native_gpr_allocator.sh
R193_BIGMAP=1 sh tests/r193/native_large_memory.sh
sh tests/r193/raw_typed_gate.sh
sh tests/r192/native_descriptor_pool.sh
sh tests/r191/native_slices.sh
sh tests/r190/native_buffer_bulk.sh
sh tests/r182/native_optimizer.sh
sh tests/r185/native_multifunction.sh
sh tests/r180/check_baseline_isa.sh
./kru bootstrap
printf 'R195 assembly-native backend and public CLI rebuilt and verified\n'
