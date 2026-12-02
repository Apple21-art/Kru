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
python3 "$root/tests/r313/test_speed.py" $guest
python3 "$root/tests/r313/test_frames.py" $guest
python3 "$root/tests/r313/test_division.py" $guest
sh "$root/tools/development/run_r312_checks.sh" "$mode"
