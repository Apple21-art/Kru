#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
mode=${1:---quick}
case "$mode" in --quick|--full) ;; *) exit 2;; esac
python3 "$ROOT/tests/r308/test_coverage_contract.py"
if [ "$mode" = --full ]; then
    python3 "$ROOT/tests/r308/test_tables.py" --qemu
    python3 "$ROOT/tests/r308/test_limits.py"
else
    python3 "$ROOT/tests/r308/test_tables.py"
fi
python3 "$ROOT/tests/r308/test_library.py"
python3 "$ROOT/tests/r308/test_import_inventory.py"
python3 "$ROOT/tests/r308/test_source.py"
python3 "$ROOT/tests/r308/test_generated.py"
KRU_TEST_LOOKUP_PUBLICATION=1 python3 "$ROOT/tests/r298/test_publication_adversarial.py"
sh "$ROOT/tools/development/run_r307_checks.sh" "$mode"
