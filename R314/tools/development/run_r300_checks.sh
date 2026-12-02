#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) exit 2;;esac
python3 "$ROOT/tests/r300/test_coverage_contract.py"
python3 "$ROOT/tests/r300/test_operand_reuse.py"
if [ "$full" -eq 1 ];then python3 "$ROOT/tests/r300/test_qemu_reuse.py";fi
sh "$ROOT/tools/development/run_r299_checks.sh" "$(if [ "$full" -eq 1 ];then echo --full;else echo --quick;fi)"
echo 'R300 phased operand reuse gate PASSED; full v1 and universal competitor gates remain BLOCKED.'
