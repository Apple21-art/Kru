#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
export PYTHONDONTWRITEBYTECODE=1
mode=${1:---quick}
case "$mode" in
    --full) guest=--qemu ;;
    --quick) guest= ;;
    *) exit 2 ;;
esac
python3 "$root/tests/r314/test_bootstrap.py"
python3 "$root/tests/r314/stages.py"
python3 "$root/tests/r314/test_arrays.py" $guest
python3 "$root/tests/r314/test_adler.py" $guest
sh "$root/tools/development/run_r313_checks.sh" "$mode"
