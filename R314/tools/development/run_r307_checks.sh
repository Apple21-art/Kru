#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
mode=${1:---quick}
case "$mode" in --quick|--full) ;; *) exit 2;; esac
python3 "$ROOT/tests/r307/test_coverage_contract.py"
python3 "$ROOT/tests/r307/test_recurrence.py"
python3 "$ROOT/tests/r307/test_source.py"
KRU_TEST_RECURRENCE_PUBLICATION=1 python3 "$ROOT/tests/r298/test_publication_adversarial.py"
if [ "$mode" = --full ]; then
    python3 "$ROOT/tests/r307/test_budget.py"
    python3 "$ROOT/tests/r307/test_qemu.py"
fi
sh "$ROOT/tools/development/run_r306_checks.sh" "$mode"
