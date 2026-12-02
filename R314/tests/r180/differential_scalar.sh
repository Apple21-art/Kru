#!/bin/sh
# Deterministic source-level differential + independent arithmetic oracle.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
total=120
i=1
while [ "$i" -le "$total" ]; do
  limit=$(( i % 13 + 3 ))
  skip=$(( i % 5 + 2 ))
  break_at=$(( i % 12 + 3 ))
  bias=$(( i % 7 ))
  {
    echo 'fn main() -> i32 {'
    echo "  let bias := $bias;"
    echo '  var i := 0;'
    echo '  var sum := 0;'
    echo "  while i < $limit {"
    echo '    i += 1;'
    echo "    if i == $skip { continue; }"
    echo "    if i > $break_at { break; }"
    echo '    sum += i * 2 + bias;'
    echo '  }'
    echo '  ret sum;'
    echo '}'
  } > "$T/input.kru"
  "$ROOT/kru" wide-build "$T/input.kru" "$T/wide.elf" >"$T/stdout" 2>"$T/stderr" || {
    cat "$T/stderr" >&2; echo "FAIL wide compile case $i" >&2; exit 1;
  }
  "$ROOT/kru" build "$T/input.kru" "$T/old.elf" >"$T/stdout" 2>"$T/stderr" || {
    cat "$T/stderr" >&2; echo "FAIL original compile case $i" >&2; exit 1;
  }
  j=0; value=0
  while [ "$j" -lt "$limit" ]; do
    j=$(( j + 1 ))
    [ "$j" -eq "$skip" ] && continue
    [ "$j" -gt "$break_at" ] && break
    value=$((value+j*2+bias))
  done
  expected=$((value%256))
  set +e
  "$T/wide.elf"; wide=$?
  "$T/old.elf"; old=$?
  set -e
  [ "$wide" -eq "$expected" ] && [ "$old" -eq "$expected" ] || {
    echo "FAIL case $i: wide=$wide old=$old expected=$expected" >&2; exit 1;
  }
  rm -f "$T/wide.elf" "$T/old.elf"
  i=$((i+1))
done
echo "PASS $total oracle + original-versus-wide source comparisons"
