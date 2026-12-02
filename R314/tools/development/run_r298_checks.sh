#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) echo 'usage: run_r298_checks.sh [--quick|--full]' >&2;exit 2;;esac
export PYTHONDONTWRITEBYTECODE=1
python3 "$ROOT/tests/r298/test_adversarial_loops.py"
python3 "$ROOT/tests/r298/test_contracts_and_proofs.py"
python3 "$ROOT/tests/r298/test_publication_adversarial.py"
python3 "$ROOT/tests/r298/test_coverage_contract.py"
sh "$ROOT/tools/development/run_r297_checks.sh" "$(if [ "$full" -eq 1 ];then echo --full;else echo --quick;fi)"
echo 'R298 bounded-profile correctness gate PASSED; coverage gaps, full v1 and all-competitor gates remain BLOCKED.'
