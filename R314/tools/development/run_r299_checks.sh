#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) echo 'usage: run_r299_checks.sh [--quick|--full]' >&2;exit 2;;esac
export PYTHONDONTWRITEBYTECODE=1
python3 "$ROOT/tests/r299/test_coverage_contract.py"
python3 "$ROOT/tests/r299/test_bit_linear.py"
python3 "$ROOT/tests/r299/test_matrix_packets.py"
KRU_TEST_MATRIX_PUBLICATION=1 python3 "$ROOT/tests/r298/test_publication_adversarial.py"
if [ "$full" -eq 1 ];then
 python3 "$ROOT/tests/r299/test_qemu_compat.py"
else
 echo 'QEMU compatibility not run in quick mode; use --full with qemu-x86_64.'
fi
sh "$ROOT/tools/development/run_r298_checks.sh" "$(if [ "$full" -eq 1 ];then echo --full;else echo --quick;fi)"
echo 'R299 bounded bit-transformation gate PASSED; full v1 and all-competitor gates remain BLOCKED.'
