#!/bin/sh
# R227 native SSA-def/use-to-Machine lowering and verified fallback.
# This is the production assembly compiler, not an external code generator.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
BIN=${KRU_R227_BIN:-"$ROOT/kru-wide180"}
CLI=${KRU_R227_CLI:-"$ROOT/kru"}
REF="$ROOT/tests/r227/reference-r226-wide"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { echo "R227 SSA lowering FAIL: $*" >&2; exit 1; }
[ -x "$BIN" ] && [ -x "$CLI" ] && [ -x "$REF" ] || fail 'binaries missing'
for fixture in pure_mutable multiple_functions i64_scalar f64_scalar branch_fallback owner_fallback; do
 for mode in normal baseline; do
  opt=''; [ "$mode" = baseline ] && opt='--baseline'
  rm -f "$T/ref.elf" "$T/new.elf"
  "$REF" "tests/r227/$fixture.kru" "$T/ref.elf" $opt || fail "reference $fixture/$mode"
  "$BIN" "tests/r227/$fixture.kru" "$T/new.elf" --ssa-lower $opt || fail "new $fixture/$mode"
  set +e
  "$T/ref.elf" </dev/null >"$T/ref.out" 2>"$T/ref.err"; a=$?
  "$T/new.elf" </dev/null >"$T/new.out" 2>"$T/new.err"; b=$?
  set -e
  [ "$a" = "$b" ] || fail "$fixture/$mode status $a/$b"
  cmp -s "$T/ref.out" "$T/new.out" || fail "$fixture/$mode stdout"
  cmp -s "$T/ref.err" "$T/new.err" || fail "$fixture/$mode stderr"
  case "$fixture" in
   pure_mutable)
    [ "$(wc -c < "$T/new.elf")" -lt "$(wc -c < "$T/ref.elf")" ] || fail 'no real codegen win on mutable fixture'
    [ "$b" = 5 ] || fail 'pure result' ;;
   branch_fallback|owner_fallback)
    cmp -s "$T/ref.elf" "$T/new.elf" || fail "unsafe fallback rewrite: $fixture/$mode" ;;
   i64_scalar) [ "$b" = 44 ] || fail 'i64 result';;
   f64_scalar) [ "$b" = 77 ] || fail 'f64 result';;
  esac
  n=$((n+6))
 done
done
# Public CLI and canonical typed input must use precisely the same lowering.
"$CLI" emit-ir tests/r227/pure_mutable.kru "$T/input.krmach" || fail 'CLI emit-ir'
"$CLI" ssa-lower-build tests/r227/pure_mutable.kru "$T/source.elf" || fail 'CLI source lower'
"$CLI" ssa-lower-build "$T/input.krmach" "$T/typed.elf" || fail 'CLI typed-IR lower'
cmp -s "$T/source.elf" "$T/typed.elf" || fail 'source/typed Machine parity'
set +e
"$T/source.elf" >/dev/null; rc=$?
set -e
[ "$rc" = 5 ] || fail 'CLI result'
n=$((n+5))
# Rejected programs cannot publish even a partial executable.
for bad in tests/r216/reject_moved_from.kru tests/r219/raw_bad_count_type.raw; do
 rm -f "$T/invalid.elf"
 if "$BIN" "$bad" "$T/invalid.elf" --ssa-lower >/dev/null 2>&1; then fail "accepted invalid $bad"; fi
 [ ! -e "$T/invalid.elf" ] || fail 'published invalid ELF'
 n=$((n+2))
done
# Old-style CFG SSA source keeps original behavior and output identity.
"$BIN" tests/r223/phi_loop.kru "$T/phi.elf" --ssa-lower || fail 'PHI fallback'
"$REF" tests/r223/phi_loop.kru "$T/phi-ref.elf" || fail 'reference PHI'
cmp -s "$T/phi.elf" "$T/phi-ref.elf" || fail 'loop changed under fallback'
n=$((n+3))
# A large source program must not exceed a renamed-register analysis limit.
awk 'BEGIN { print "fn main()->i32 {var x:i32=0;"; for(i=0;i<5300;i++)print "x=x+1;"; print "ret x;}";}' > "$T/large.kru"
"$BIN" "$T/large.kru" "$T/large.elf" --ssa-lower || fail 'large fallback compile'
set +e
"$T/large.elf" >/dev/null; rc=$?
set -e
[ "$rc" = 180 ] || fail 'large function wrong result'
n=$((n+2))
# Deliberately forge an SSA allocation destination. The independent native
# correspondence audit must reject before opening the ELF.
as --64 -I "$ROOT" --defsym R227_NEGATIVE_LOWER_TEST=1 -o "$T/fault.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/fault-compiler" "$T/fault.o"
if "$T/fault-compiler" tests/r227/pure_mutable.kru "$T/fault.elf" --ssa-lower >/dev/null 2>&1; then fail 'corrupted Machine mapping accepted'; fi
[ ! -e "$T/fault.elf" ] || fail 'fault injection published ELF'
n=$((n+3))
printf 'R227 native SSA-to-Machine lowering: %s targeted checks passed\n' "$n"
