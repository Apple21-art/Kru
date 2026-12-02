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
# Assembly rebuild and native HIR/SSA release gates. Python runs test oracles.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$root"
sh tools/development/rebuild_r227_native.sh
python3 tests/r229/compile_scaling.py
python3 tests/r229/pinned_wide.py
python3 tests/r81/sha256_oracle.py --dispatch --json /dev/null
python3 tests/r81/sha256_oracle.py --force-scalar --json /dev/null
python3 tests/r228/native_ssa_cfg.py
python3 tests/r228/raw_cfg_oracle.py
python3 tests/r228/memory_oracle.py
sh tests/r228/native_faults.sh
sh tests/r223/native_typed_ssa.sh
sh tests/r223/native_ssa_graph.sh
sh tests/r223/generated_cfg_ssa.sh
sh tests/r213/native_buffer_ownership.sh
sh tests/r214/native_lexical_cleanup.sh
sh tests/r215/native_owned_contract.sh
sh tests/r216/native_cfg_owned_returns.sh
sh tests/r217/native_owned_parameters.sh
sh tests/r218/native_multitrack.sh
sh tests/r219/native_multisystem.sh
sh tests/r220/native_multi_architecture.sh
KRU_R222_STACK_PROBES=1 KRU_R229_COMPARE_LEGACY=1 sh tests/r220/native_allocator_differential.sh
sh tests/r221/native_integration.sh
printf 'R229 native block SSA, verification, lowering, SHA and bootstrap PASS\n'
