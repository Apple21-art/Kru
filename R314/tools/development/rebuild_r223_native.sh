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
# R223: native typed SSA PHI graph, deterministic IR export and optional SSA build audit; R222: verified typed IR interchange and stack guard probing; R218: multi-track native SSE2 float, XMM reuse, raw Linux syscall and debug IR audit; R216: CFG ownership paths, moves and lexical blocks; R215: lexical ownership and buffer operand liveness + inherited R213..R180
# inherited gates. Production compiler is assembly-only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -I "$ROOT" -o "$T/wide.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/kru-wide180" "$T/wide.o"
install -m 755 "$T/kru-wide180" kru-wide180
sha256sum kru-wide180 | perl -ne 'print pack("H*", (split)[0])' > compiler/machine/wide180.sha256
[ "$(wc -c <compiler/machine/wide180.sha256)" -eq 32 ]
sh tools/development/build_native_driver180.sh
sh tests/r223/native_ssa_graph.sh
sh tests/r223/native_typed_ssa.sh
sh tests/r223/generated_cfg_ssa.sh
sh tests/r222/native_ir_pipeline.sh
sh tests/r222/native_stack_probes.sh
export KRU_R222_STACK_PROBES=1
sh tests/r221/native_integration.sh
sh tests/r220/native_multi_architecture.sh
sh tests/r220/native_allocator_differential.sh
sh tests/r219/native_multisystem.sh
sh tests/r188/native_narrow_types.sh
sh tests/r218/native_multitrack.sh
sh tests/r217/native_owned_parameters.sh
sh tests/r217/native_arity_differential.sh
sh tests/r216/native_cfg_owned_returns.sh
sh tests/r215/native_owned_contract.sh
sh tests/r214/native_lexical_cleanup.sh
sh tests/r213/native_buffer_ownership.sh
sh tests/r212/native_priority_allocator.sh
sh tests/r212/native_highpressure_differential.sh
sh tests/r211/native_worklist_verifier.sh
sh tests/r211/branch_fuzz_differential.sh
sh tests/r210/native_scaling.sh
sh tests/r209/native_tailcalls.sh
sh tests/r208/native_ieee_fenv_clz.sh
sh tests/r207/native_ieee_optimizer_and_eintr.sh
sh tests/r206/native_lexical_unwind_and_compact_calls.sh
sh tests/r205/sysv_float_and_dwarf_locations.sh
# R203's binary-identity comparison must account for the deliberate change
# in floating-point call convention, while still checking semantic parity.
export KRU_ABI_SYSV=1
export KRU_TAILCALL_ABI=1
export KRU_WIDE_CAPACITY_R210=1
export KRU_UNIFIED_FALLBACK_R219=1
sh tests/r204/native_integrated.sh
sh tests/r203/native_cpu_dispatch.sh
sh tests/r202/debug_and_unsigned.sh
sh tests/r202/rounding_reference.sh
sh tests/r201/global_immutable_differential.sh
sh tests/r201/native_float_conversion.sh
sh tests/r201/raw_float_gate.sh
sh tests/r200/native_strength_and_safety.sh
sh tests/r199/integrated_backend.sh
sh tests/r198/multi_pass_native.sh
sh tests/r197/native_block_cse.sh
sh tests/r196/native_value_reuse.sh
sh tests/r195/native_gpr_allocator.sh
sh tests/r194/native_stack_coloring.sh
R193_BIGMAP=1 sh tests/r193/native_large_memory.sh
sh tests/r193/raw_typed_gate.sh
sh tests/r192/native_descriptor_pool.sh
sh tests/r191/native_slices.sh
sh tests/r190/native_buffer_bulk.sh
sh tests/r189/native_buffers_and_f64.sh
sh tests/r182/native_optimizer.sh
sh tests/r184/automatic_wide_fallback.sh
sh tests/r185/native_multifunction.sh
sh tests/r180/check_baseline_isa.sh
./kru bootstrap
printf 'Kru R223 typed SSA graph, R222 interchange and full R221-to-R180 regressions verified\n'
