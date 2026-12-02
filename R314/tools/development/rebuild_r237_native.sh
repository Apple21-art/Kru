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
# R237 full native rebuild and regression. Offline scripts are test harnesses;
# generated compiler and program execution require no Python, C, or LLVM.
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
python3 tests/r235_cost_model.py
python3 tests/r236_native_byte_maps.py
python3 tests/r236_native_chain_maps.py
python3 tests/r237_native_chain3.py
python3 tests/r237_native_dual_load.py
python3 tests/r237_machine_replay.py
python3 tests/r229/compile_scaling.py
sh tests/r205/sysv_float_and_dwarf_locations.sh
sh tests/r217/native_owned_parameters.sh
sh tests/r220/native_multi_architecture.sh
if [ "${R237_DEEP:-0}" = 1 ]; then
  # R220's strict comparison against R219 is no longer a valid byte-output
  # invariant for the R235/R236 backends (debug seed 22 already differed in
  # R235). Preserve the historical test unmodified, and check R235 exact
  # output plus R219 observable-runtime parity instead.
  python3 tests/r236_allocator_compat.py
  python3 tests/r228/raw_cfg_oracle.py
  python3 tests/r228/memory_oracle.py
  python3 tests/r228/native_ssa_cfg.py
  printf 'R235 exact-ELF / R219 runtime allocator compatibility and CFG/memory oracle checks passed.\n'
else
  printf 'Deep allocator and CFG/memory oracles not run; set R237_DEEP=1.\n'
fi
python3 tests/r235_cpu_matrix.py
printf 'R237 triple-stage and dual-source native SIMD; inherited cost-model, SSA, ABI, ownership and ISA tests passed.\n'
printf 'QEMU cross-generation execution is reported separately (may be SKIPPED).\n' 
