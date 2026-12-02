#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) exit 2;;esac
python3 "$ROOT/tests/r302/test_coverage_contract.py"
python3 "$ROOT/tests/r302/test_const_multiply.py"
if [ "$full" -eq 1 ];then python3 "$ROOT/tests/r302/test_qemu_multiply.py";else echo 'Quick mode omits QEMU compatibility.';fi
sh "$ROOT/tools/development/run_r301_checks.sh" "$(if [ "$full" -eq 1 ];then echo --full;else echo --quick;fi)"
echo 'R302 native constant-multiply gate PASSED; full v1 and universal competitor gates remain BLOCKED.'
