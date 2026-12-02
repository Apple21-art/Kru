#!/bin/sh
# R220: production IR audit, native console EINTR retry, allocator and ABI.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R220_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
fail(){ echo "R220 regression FAIL: $*" >&2; exit 1; }
for mode in opt debug baseline combined; do
 flags=''
 case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
 for name in console_mixed console_eof; do
  rm -f "$T/a.elf"
  "$BIN" "$ROOT/tests/r220/$name.kru" "$T/a.elf" $flags || fail "$name compilation ($mode)"
  checks=$((checks+1))
  set +e
  if [ "$name" = console_mixed ]; then printf D | "$T/a.elf" >"$T/out" 2>"$T/err"; else "$T/a.elf" </dev/null >"$T/out" 2>"$T/err"; fi
  rc=$?
  set -e
  if [ "$name" = console_mixed ]; then expect_rc=70; expect_out=ABCE; else expect_rc=78; expect_out=Z; fi
  [ "$rc" -eq "$expect_rc" ] || fail "$name exited $rc ($mode), expected $expect_rc"
  [ "$(cat "$T/out")" = "$expect_out" ] || fail "$name bad output ($mode)"
  [ ! -s "$T/err" ] || fail "$name stderr ($mode)"
  checks=$((checks+3))
  if [ "$mode" = baseline ]; then
   # The machine code, not just assembly source, must actually retry EINTR.
   dd if="$T/a.elf" of="$T/code" bs=1 skip=256 2>/dev/null
   objdump -D -b binary -m i386:x86-64 -M intel "$T/code" >"$T/dis"
   grep -q 'cmp.*eax,0xfffffffc' "$T/dis" || fail "$name emitted no EINTR check"
   if grep -Eqi '^[[:space:]]*[[:xdigit:]]+:[[:space:]]+([[:xdigit:]]{2}[[:space:]]+)+(v[a-z0-9]+|lzcnt|tzcnt|popcnt)([[:space:]]|$)' "$T/dis"; then fail "nonbaseline ISA in $name"; fi
   checks=$((checks+2))
  fi
 done
 # The post-optimization typed audit must reject malformed IR in all modes.
 for bad in "$ROOT"/tests/r218/invalid_syscall_wrong_stage_tag.raw "$ROOT"/tests/r219/raw_bad_count_type.raw; do
  rm -f "$T/bad.elf"
  if "$BIN" "$bad" "$T/bad.elf" $flags >/dev/null 2>"$T/err"; then fail "accepted bad IR $(basename "$bad") ($mode)"; fi
  [ ! -e "$T/bad.elf" ] || fail 'published invalid ELF'
  checks=$((checks+2))
 done
done
printf 'R220 native compiler/console/IR integration: %s checks passed\n' "$checks"
