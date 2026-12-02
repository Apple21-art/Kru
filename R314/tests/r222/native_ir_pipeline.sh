#!/bin/sh
# R222: verify native, two-stage typed Machine IR interchange and checks.
# Production compiler and driver remain assembly-only. No host codegen.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R222_BIN:-"$ROOT/kru-wide180"}
DRIVER=${KRU_R222_DRIVER:-"$ROOT/kru"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R222 IR pipeline FAIL: $*" >&2; exit 1; }
for spec in \
  tests/r218/chain_fp.kru \
  tests/r218/sqrt_exact.kru \
  tests/r218/linux_syscall6.kru \
  tests/r214/call_own_order.kru \
  tests/r215/basic.kru \
  tests/r216/local_move.kru \
  tests/r217/basic.kru \
  tests/r217/two_owners_mixed16.kru \
  tests/r219/roundtrip.kru; do
  for mode in opt baseline; do
    flag=''
    [ "$mode" = baseline ] && flag='--baseline'
    rm -f "$T/direct" "$T/from_ir" "$T/typed.krmach" "$T/typed2.krmach" "$T/checked"
    "$BIN" "$ROOT/$spec" "$T/direct" --legacy $flag || fail "source compile $spec/$mode"
    "$BIN" "$ROOT/$spec" "$T/typed.krmach" $flag --emit-ir || fail "IR export $spec/$mode"
    "$BIN" "$T/typed.krmach" "$T/from_ir" --scalar-loops $flag || fail "IR import $spec/$mode"
    cmp -s "$T/direct" "$T/from_ir" || fail "not bit-for-bit ELF parity $spec/$mode"
    n=$((n+3))
    "$BIN" "$ROOT/$spec" "$T/typed2.krmach" --emit-ir $flag || fail "IR export nondeterminism $spec/$mode"
    cmp -s "$T/typed.krmach" "$T/typed2.krmach" || fail "nondeterministic typed IR $spec/$mode"
    n=$((n+2))
    "$BIN" "$T/typed.krmach" "$T/checked" --check $flag || fail "IR verify $spec/$mode"
    [ ! -e "$T/checked" ] || fail "check published file $spec/$mode"
    n=$((n+2))
    set +e
    "$T/direct" </dev/null >"$T/direct.out" 2>"$T/direct.err"; d=$?
    "$T/from_ir" </dev/null >"$T/from_ir.out" 2>"$T/from_ir.err"; r=$?
    set -e
    [ "$d" -eq "$r" ] || fail "exit parity $spec/$mode: $d $r"
    cmp -s "$T/direct.out" "$T/from_ir.out" || fail "stdout parity $spec/$mode"
    cmp -s "$T/direct.err" "$T/from_ir.err" || fail "stderr parity $spec/$mode"
    n=$((n+3))
  done
done
# The public driver must use the same pinned compiler and produce an artifact
# consumed without any translation layer or external assembler/linker.
rm -f "$T/public.krmach" "$T/public.elf" "$T/direct.elf"
"$DRIVER" emit-ir "$ROOT/tests/r218/chain_fp.kru" "$T/public.krmach" || fail 'driver IR export'
"$DRIVER" wide-build "$T/public.krmach" "$T/public.elf" --scalar-loops || fail 'driver IR import'
"$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/direct.elf" --legacy || fail 'driver comparison'
cmp -s "$T/public.elf" "$T/direct.elf" || fail 'public driver parity'
"$DRIVER" wide-check "$ROOT/tests/r218/chain_fp.kru" || fail 'driver semantic check'
"$DRIVER" wide-check "$T/public.krmach" --baseline || fail 'driver typed IR check'
if "$DRIVER" wide-check "$ROOT/tests/r216/reject_moved_from.kru" >/dev/null 2>&1; then fail 'driver accepted invalid owner'; fi
n=$((n+7))
# IR publication is nonexecutable even though the ELF publisher is shared.
for mask in 022 077; do
  rm -f "$T/mode.krmach" "$T/mode.elf"
  (umask "$mask"; "$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/mode.krmach" --emit-ir) || fail 'IR mode'
  (umask "$mask"; "$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/mode.elf") || fail 'ELF mode'
  if [ "$mask" = 022 ]; then want_ir=644; want_elf=755; else want_ir=600; want_elf=700; fi
  [ "$(stat -c %a "$T/mode.krmach")" = "$want_ir" ] || fail 'IR permissions'
  [ "$(stat -c %a "$T/mode.elf")" = "$want_elf" ] || fail 'ELF permissions'
  n=$((n+4))
done
# Check-only doesn't publish, even if its output pathname already exists.
echo sentinel > "$T/existing"
"$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/existing" --check || fail 'check-only existing'
[ "$(cat "$T/existing")" = sentinel ] || fail 'check overwrote existing'
n=$((n+2))
# Invalid source/raw typed IR and conflicting modes fail closed and do not
# create any output file. Existing output must never be overwritten.
for bad in "$ROOT/tests/r219/raw_bad_count_type.raw" "$ROOT/tests/r216/reject_moved_from.kru"; do
  for op in '--check' '--emit-ir'; do
    rm -f "$T/rejected"
    if "$BIN" "$bad" "$T/rejected" "$op" >/dev/null 2>&1; then fail "accepted $bad $op"; fi
    [ ! -e "$T/rejected" ] || fail "published invalid $bad $op"
    n=$((n+2))
  done
done
for modes in '--emit-ir --check' '--check --emit-ir' '--emit-ir --debug'; do
  rm -f "$T/rejected"
  if "$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/rejected" $modes >/dev/null 2>&1; then fail 'accepted conflicting modes'; fi
  [ ! -e "$T/rejected" ] || fail 'published conflicting modes'
  n=$((n+2))
done
printf 'existing IR\n' > "$T/existing.ir"
if "$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/existing.ir" --emit-ir >/dev/null 2>&1; then fail 'overwrote existing IR'; fi
[ "$(cat "$T/existing.ir")" = 'existing IR' ] || fail 'damaged existing IR'
n=$((n+2))
# Verbatim raw Machine interchange; this path must not rewrite potentially
# meaningful binary bytes or silently truncate trailing typed witnesses.
rm -f "$T/rawcopy.krmach"
"$BIN" "$T/public.krmach" "$T/rawcopy.krmach" --emit-ir || fail 'raw IR export'
cmp -s "$T/public.krmach" "$T/rawcopy.krmach" || fail 'raw IR mutation'
n=$((n+2))
[ "$(head -c 8 "$T/public.krmach")" = 'KRMAC178' ] || fail 'wire magic'
n=$((n+1))
printf 'R222 native typed IR boundary: %s checks passed\n' "$n"
