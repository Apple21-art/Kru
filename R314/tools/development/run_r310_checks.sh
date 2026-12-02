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
python3 "$root/tests/r310/test_accumulator.py" $guest
python3 "$root/tests/r310/test_public.py" $guest
python3 "$root/tests/r310/test_cast_replay.py"
python3 "$root/tests/r310/test_library_mix.py"
sh "$root/tools/development/run_r309_checks.sh" "$mode"
