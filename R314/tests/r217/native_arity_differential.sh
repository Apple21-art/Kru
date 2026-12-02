#!/bin/sh
# Static deterministic 1..16 mixed ABI fixtures, supplied with the source kit.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R217_BIN:-$ROOT/kru-wide180}
D="$ROOT/tests/r217/differential"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
for mode in opt debug baseline combined; do
 flags=''
 case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
 while read -r file expected; do
  rm -f "$T/a.elf"
  "$BIN" "$D/$file" "$T/a.elf" $flags >"$T/out" 2>"$T/err" || { echo "compile failed $file/$mode: $(cat "$T/err")" >&2; exit 1; }
  set +e
  "$T/a.elf" >"$T/out" 2>"$T/err"
  rc=$?
  set -e
  [ "$rc" -eq "$expected" ] || { echo "R217 differential FAIL $file/$mode: $rc instead of $expected" >&2; exit 1; }
  [ ! -s "$T/out" ] && [ ! -s "$T/err" ] || { echo "unexpected output $file/$mode" >&2; exit 1; }
  n=$((n+3))
 done < "$D/expected.txt"
done
printf 'R217 1..16-argument mixed SysV owned transfer: %s checks passed\n' "$n"
