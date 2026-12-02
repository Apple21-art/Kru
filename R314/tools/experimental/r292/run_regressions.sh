#!/bin/sh
# R292 full-feature integration gate, including legacy/native differential
# semantics and the unchanged mature ABI/debugger paths. Host-side only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
TEMP=$(mktemp -d "${TMPDIR:-/tmp}/kru-r292-test.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TEMP"; }
trap cleanup EXIT HUP INT TERM
export PYTHONDONTWRITEBYTECODE=1
export KRU_R292_REPORT="$TEMP/full-feature-gate.json"
sh "$ROOT/tools/experimental/r292/rebuild.sh"
python3 "$ROOT/tests/r292/test_full_feature_gate.py"
python3 "$ROOT/tests/r292/test_runtime_abi_matrix.py"
python3 "$ROOT/tests/r292/test_unified_dispatch.py"
python3 "$ROOT/tests/r292/test_abi_malformed.py"
python3 "$ROOT/tests/r292/test_release_safety.py"
sh "$ROOT/tools/experimental/r291/run_regressions.sh"
python3 "$ROOT/tests/r271/test_pair_source.py"
python3 "$ROOT/tests/r276/test_native_loop_ssa.py"
python3 "$ROOT/tests/r281/test_64bit_call_returns.py"
KRU_R205_BIN="$ROOT/kru-wide180" sh "$ROOT/tests/r205/sysv_float_and_dwarf_locations.sh"
KRU_R206_BIN="$ROOT/kru-wide180" sh "$ROOT/tests/r206/native_lexical_unwind_and_compact_calls.sh"
python3 "$ROOT/tools/development/verify_tree.py"
echo 'R292 multi-feature integration regression suite PASSED (v1 retirement remains blocked)'
