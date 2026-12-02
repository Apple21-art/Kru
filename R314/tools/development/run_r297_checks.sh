#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) echo 'usage: run_r297_checks.sh [--quick|--full]' >&2;exit 2;;esac
export PYTHONDONTWRITEBYTECODE=1
python3 "$ROOT/tests/r297/test_loop_summary.py"
sh "$ROOT/tools/development/run_r296_checks.sh" "$(if [ "$full" -eq 1 ];then echo --full;else echo --quick;fi)"
echo 'R297 verified loop summaries PASSED; all-competitor target and full-language v1 remain BLOCKED.'
