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
# R234 production assembly rebuild, hash-pinned driver, and targeted regression.
# Uses Python/objdump ONLY as offline test oracles; compiler is freestanding ELF.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$root"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
as --64 -I "$root" -o "$tmp/kru-wide.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
   -o "$tmp/kru-wide180" "$tmp/kru-wide.o"
install -m 755 "$tmp/kru-wide180" ./kru-wide180
sha256sum ./kru-wide180 | perl -ne 'print pack("H*", (split)[0])' > compiler/machine/wide180.sha256
sh tools/development/build_native_driver180.sh
sh tests/r180/check_baseline_isa.sh
python3 tests/r230/native_vector.py
python3 tests/r230/native_unroll.py
python3 tests/r230/native_branch.py
python3 tests/r231/native_multi_loop.py
python3 tests/r231/differential_fuzz.py
python3 tests/r232/native_mixed_optimizer.py
python3 tests/r233_native_capacity.py
python3 tests/r233_native_literals.py
python3 tests/r234_code_budget.py
python3 tests/r234_modes.py
python3 tests/r229/compile_scaling.py
python3 tests/r229/pinned_wide.py
printf 'R234 assembly-native optimization, SSA regression, pinned driver, baseline ISA PASS\n'
