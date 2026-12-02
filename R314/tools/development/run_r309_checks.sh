#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
case "${1:---quick}" in
  --quick) python3 "$ROOT/tests/r309/test_capacity.py";;
  --full) python3 "$ROOT/tests/r309/test_capacity.py" --qemu;;
  *) exit 2;;
esac
python3 "$ROOT/tests/r309/test_fallback.py"
python3 "$ROOT/tests/r309/test_import_math.py"
sh "$ROOT/tools/development/run_r308_checks.sh" "${1:---quick}"
