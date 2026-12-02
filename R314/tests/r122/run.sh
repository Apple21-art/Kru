#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r122/test_machine.py compiler/prebuilt/kru-machine37.elf
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r122.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
# The production machine backend accepts pinned bytes without a host toolchain.
PATH=/nonexistent compiler/prebuilt/kru-machine37.elf < tests/r122/fixtures/pair-42.krmach > "$w/pair.elf"
chmod +x "$w/pair.elf"
set +e
"$w/pair.elf"; result=$?
set -e
[ "$result" = 42 ]
bash tests/r121/run.sh >/dev/null
printf 'R122 PASS: native CALL2/RET2 tests, typed legacy ABI parity, no-host machine stage, R0/R2 bootstrap\n'
