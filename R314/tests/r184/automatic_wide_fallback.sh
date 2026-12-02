#!/bin/sh
# R184: no Python, no host compiler. Exercises the real native Kru CLI.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
COUNT=0
fail() { echo "FAIL R184: $*" >&2; exit 1; }
expect_status() {
  want=$1; shift
  set +e
  "$@" >"$T/last.out" 2>"$T/last.err"
  got=$?
  set -e
  [ "$got" -eq "$want" ] || fail "expected status $want, got $got: $* ($(head -c 150 "$T/last.err"))"
  COUNT=$((COUNT+1))
}
cat > "$T/simple.kru" <<'KRU'
fn main()->i32 { let x := 19; ret x+7; }
KRU
{
  echo 'fn main()->i32 { var s:=0; var i:=0; while i < 2 { i += 1;'
  j=0; while [ "$j" -lt 300 ]; do echo 's += i;'; j=$((j+1)); done
  echo '} ret s; }'
} > "$T/pressure.kru"
# R184 unified-build originally exposed only the narrow 254-register path.
# R219 deliberately unifies it with the verified wide-backend fallback;
# preserve the original frozen test unless the new release flag is present.
if [ "${KRU_UNIFIED_FALLBACK_R219:-0}" = 1 ]; then
  expect_status 0 "$ROOT/kru" unified-build "$T/pressure.kru" "$T/narrow.elf"
  [ -x "$T/narrow.elf" ] || fail 'unified-build fallback missing executable'
  expect_status 132 "$T/narrow.elf"
else
  expect_status 1 "$ROOT/kru" unified-build "$T/pressure.kru" "$T/narrow.elf"
  grep -q 'maximum 254 virtual registers per function' "$T/last.err" || fail 'missing baseline capacity diagnostic'
  COUNT=$((COUNT+1))
  [ ! -e "$T/narrow.elf" ] || fail 'baseline error published output'
fi
for cmd in build fast-build; do
  expect_status 0 "$ROOT/kru" "$cmd" "$T/pressure.kru" "$T/$cmd.elf"
  [ -x "$T/$cmd.elf" ] || fail "$cmd missing executable"
  expect_status 132 "$T/$cmd.elf"
done
cmp "$T/build.elf" "$T/fast-build.elf" || fail 'fallback build paths differ'
COUNT=$((COUNT+1))
# The wide fallback must also cover run, check, and default output names.
expect_status 0 "$ROOT/kru" check "$T/pressure.kru"
grep -q 'checks passed' "$T/last.out" || fail 'check did not report success'
COUNT=$((COUNT+1))
for cmd in run fast-run; do
  expect_status 132 "$ROOT/kru" "$cmd" "$T/pressure.kru"
  grep -q 'executed program exited with status 132' "$T/last.err" || fail "$cmd mislabels the program status"
  COUNT=$((COUNT+1))
done
expect_status 0 "$ROOT/kru" build "$T/pressure.kru"
[ -x "$T/pressure" ] || fail 'implicit output missing'
expect_status 132 "$T/pressure"
# Explicit run output should persist. No-output run must remove its temporary.
expect_status 132 "$ROOT/kru" run "$T/pressure.kru" "$T/explicit.elf"
[ -x "$T/explicit.elf" ] || fail 'explicit run output missing'
COUNT=$((COUNT+1))
# Scaling is not limited to a 300-operation demonstration: exercise large
# dynamic bodies which the optimizer cannot fold to a single constant.
for n in 800 2000 4000; do
  {
    echo 'fn main()->i32 { var s:=0; var i:=0; while i < 2 { i+=1;'
    j=0; while [ "$j" -lt "$n" ]; do echo 's+=i;'; j=$((j+1)); done
    echo '} ret s; }'
  } > "$T/long$n.kru"
  expect_status 0 "$ROOT/kru" fast-build "$T/long$n.kru" "$T/long$n.elf"
  want=$((n*3%256))
  expect_status "$want" "$T/long$n.elf"
done
# A genuinely unrepresentable wide function fails without changing output.
cp "$T/build.elf" "$T/overlimit-sentinel.elf"
{
  echo 'fn main()->i32 {var s:=0;var i:=0;while i<2 {i+=1;'
  # R210 deliberately lifts the former 4,095-record limit. Verify the
  # same no-overwrite property with an actually over-capacity source.
  # Without the opt-in flag, retain the frozen R184 4,100 source fixture.
  limit=4100
  if [ "${KRU_WIDE_CAPACITY_R210:-0}" = 1 ]; then limit=20000; fi
  j=0; while [ "$j" -lt "$limit" ]; do echo 's+=i;'; j=$((j+1)); done
  echo '} ret s;}'
} > "$T/overlimit.kru"
expect_status 1 "$ROOT/kru" fast-build "$T/overlimit.kru" "$T/overlimit-sentinel.elf"
cmp "$T/build.elf" "$T/overlimit-sentinel.elf" || fail 'capacity rejection changed existing executable'
COUNT=$((COUNT+1))
# Existing ordinary output remains byte-identical to the narrow compiler.
expect_status 0 "$ROOT/kru" build "$T/simple.kru" "$T/simple.elf"
expect_status 0 "$ROOT/kru" unified-build "$T/simple.kru" "$T/simple.ref.elf"
cmp "$T/simple.elf" "$T/simple.ref.elf" || fail 'normal compiled output changed'
COUNT=$((COUNT+1))
expect_status 26 "$T/simple.elf"
# Multi-function capacity fallback now succeeds and atomically replaces output.
cp "$T/simple.elf" "$T/sentinel.elf"
{
  echo 'fn helper()->i32 { ret 7; }'
  cat "$T/pressure.kru"
} > "$T/multifunction.kru"
expect_status 0 "$ROOT/kru" build "$T/multifunction.kru" "$T/sentinel.elf"
expect_status 132 "$T/sentinel.elf"
# An unsupported wide-only construct on a capacity-exceeding source must
# still fail closed, preserving the original output and diagnostic.
cp "$T/simple.elf" "$T/unsupported-sentinel.elf"
{
  echo 'fn helper(n:i32)->i32 { if n == 0 {ret 1;} else if n == 1 {ret 2;} else {ret 3;} }'
  echo 'fn main()->i32 { var s:=0; var i:=0; while i<2 {i+=1;'
  j=0; while [ "$j" -lt 300 ]; do echo 's+=i;'; j=$((j+1)); done
  echo '} ret s+helper(1); }'
} > "$T/unsupported.kru"
expect_status 1 "$ROOT/kru" build "$T/unsupported.kru" "$T/unsupported-sentinel.elf"
cmp "$T/simple.elf" "$T/unsupported-sentinel.elf" || fail 'failed wide retry corrupted output'
COUNT=$((COUNT+1))
grep -q 'maximum 254 virtual registers per function' "$T/last.err" || fail 'original capacity diagnostic lost'
COUNT=$((COUNT+1))
find "$T" -type f -name '*.kru-wide-*' | grep -q . && fail 'fallback left staged executables'
COUNT=$((COUNT+1))
# Preserve a genuine syntax/semantic diagnostic with no wide retry.
echo 'fn main()->i32 {ret missing_name;}' > "$T/invalid.kru"
expect_status 1 "$ROOT/kru" build "$T/invalid.kru" "$T/invalid.elf"
cp "$T/last.err" "$T/invalid.err"
expect_status 1 "$ROOT/kru" unified-build "$T/invalid.kru" "$T/invalid.ref.elf"
cmp "$T/invalid.err" "$T/last.err" || fail 'compiler error text changed'
COUNT=$((COUNT+1))
[ ! -e "$T/invalid.elf" ] || fail 'invalid source published output'
COUNT=$((COUNT+1))
# Resolver errors occur before source lowering: they must remain visible and
# must not accidentally scan standard input as a diagnostic file.
printf 'use std::does::not::exist;\nfn main()->i32 {ret 0;}\n' > "$T/badimport.kru"
expect_status 2 "$ROOT/kru" build "$T/badimport.kru" "$T/badimport.elf"
grep -q 'import module not found' "$T/last.err" || fail 'missing import diagnostic lost'
COUNT=$((COUNT+1))
[ ! -e "$T/badimport.elf" ] || fail 'failed resolver published output'
COUNT=$((COUNT+1))
# The debug/unfused native stage route must take the same safe fallback.
for cmd in build fast-build; do
  expect_status 0 env KRU_NATIVE_UNFUSED=1 "$ROOT/kru" "$cmd" "$T/pressure.kru" "$T/unfused-$cmd.elf"
  expect_status 132 "$T/unfused-$cmd.elf"
done
# Symlinks and source/output aliases remain protected even on fallback.
ln -s simple.elf "$T/link.elf"
expect_status 3 "$ROOT/kru" build "$T/pressure.kru" "$T/link.elf"
[ -L "$T/link.elf" ] || fail 'symlink target overwritten'
COUNT=$((COUNT+1))
expect_status 3 "$ROOT/kru" build "$T/pressure.kru" "$T/pressure.kru"
COUNT=$((COUNT+1))
# A checked trap is not converted into a compilation failure.
echo 'fn main()->i32 { var zero:=0; ret 99 / zero; }' > "$T/trap.kru"
expect_status 0 "$ROOT/kru" fast-build "$T/trap.kru" "$T/trap.elf"
expect_status 101 "$T/trap.elf"
# Pressure plus trap follows the wide path, keeping the observable trap.
{
  echo 'fn main()->i32 {var s:=0; var i:=0; while i<2 {i+=1;'
  j=0; while [ "$j" -lt 300 ]; do echo 's+=i;'; j=$((j+1)); done
  echo '} var zero:=0; ret s / zero; }'
} > "$T/wide_trap.kru"
expect_status 0 "$ROOT/kru" build "$T/wide_trap.kru" "$T/wide_trap.elf"
expect_status 101 "$T/wide_trap.elf"
# Unsupported source must still fail, never be silently accepted.
expect_status 1 "$ROOT/kru" check "$T/unsupported.kru"
expect_status 1 "$ROOT/kru" fast-build "$T/unsupported.kru" "$T/cant.elf"
printf 'PASS R184 native automatic wide fallback: %s assertions\n' "$COUNT"
