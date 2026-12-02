#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) echo 'usage: run_r296_checks.sh [--quick|--full]' >&2;exit 2;;esac
export PYTHONDONTWRITEBYTECODE=1
python3 "$ROOT/tests/r296/test_scalar_selection.py"
python3 "$ROOT/tests/r295/test_register_allocation.py"
python3 "$ROOT/tests/r294/test_publication.py"
if [ "$full" -eq 1 ];then
  sh "$ROOT/tools/development/run_r293_checks.sh" --full
else
  python3 "$ROOT/tools/development/verify_tree.py"
fi
echo 'R296 semantic regressions PASSED; all-competitor target and full-language v1 remain BLOCKED.'
