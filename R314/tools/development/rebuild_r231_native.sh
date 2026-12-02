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
# R231 assembly-native multi-loop compiler: full inherited gates + new oracles.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$root"
sh tools/development/rebuild_r230_native.sh
python3 tests/r231/native_multi_loop.py
python3 tests/r231/differential_fuzz.py
printf 'R231 native multi-loop SIMD, scalar unroll, inherited SSA, ownership, allocator and bootstrap PASS\n'
