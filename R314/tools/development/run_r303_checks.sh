#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
case "${1:---quick}" in --quick|--full) ;; *) exit 2;; esac
python3 "$ROOT/tests/r303/test_coverage_contract.py"
python3 "$ROOT/tests/r303/test_calls.py"
python3 "$ROOT/tests/r303/test_external_abi.py"
python3 "$ROOT/tests/r303/test_module_io.py"
KRU_TEST_MODULE_PUBLICATION=1 python3 "$ROOT/tests/r298/test_publication_adversarial.py"
python3 "$ROOT/tests/r294/test_cfg_ssa.py"
if [ "${1:---quick}" = --full ]; then python3 "$ROOT/tests/r303/test_qemu_calls.py"; fi
sh "$ROOT/tools/development/run_r302_checks.sh" "${1:---quick}"
