#!/bin/sh
# Complete R294 native CFG/SSA checks; --full retains R293 compatibility gates.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) echo 'usage: run_r294_checks.sh [--quick|--full]' >&2;exit 2;;esac
export PYTHONDONTWRITEBYTECODE=1
python3 "$ROOT/tests/r294/test_cfg_ssa.py"
python3 "$ROOT/tests/r294/test_publication.py"
if [ "$full" -eq 1 ];then
  sh "$ROOT/tools/development/run_r293_checks.sh" --full
else
  python3 "$ROOT/tools/development/verify_tree.py"
fi
echo 'R294 scalar CFG SSA verification PASSED; full-language v1 remains blocked.'
