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
python3 "$root/tests/r312/test_allocator.py" $guest
python3 "$root/tests/r312/test_cfg.py" $guest
python3 "$root/tests/r312/test_library.py" $guest
sh "$root/tools/development/run_r311_checks.sh" "$mode"
