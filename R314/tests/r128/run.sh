#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r128/matrix.py
# Independent historical ABI boundaries, without repeatedly nesting R121-R127.
python3 tests/r127/matrix.py
python3 tests/r124/test_typed_pair.py --cases 60
python3 tests/r123/test_tail.py
bash tests/r121/run.sh >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r128-legacy.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
for src in tests/r127/fixtures/*.kru; do
  name=${src##*/}; name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$src" "$work/$name.fast"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$src" "$work/$name.linked"
  "$work/$name.fast"; "$work/$name.linked"
done
printf 'R128 PASS: native source two-GPR returns; SSA replays; typed-machine and R127 ABI compatibility; R121 nominal checks\n'
