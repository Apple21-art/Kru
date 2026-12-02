#!/bin/sh
# R219: checked file-descriptor buffer I/O; native CLI wide fallback parity;
# typed raw packet rejection, optimized/debug/baseline and effects.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R219_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
fail(){ echo "R219 FAIL: $*" >&2; exit 1; }
for mode in opt debug baseline combined; do
 opts=''
 case "$mode" in debug) opts='--debug';; baseline) opts='--baseline';; combined) opts='--debug --baseline';; esac
 for spec in roundtrip:81:ABCD unused_effect:82:XY badfd:83:- stale_view:101:- oversize:101:- fd_loop:84:ZZZ; do
  name=${spec%%:*}; tail=${spec#*:}; expected=${tail%%:*}; bytes=${tail#*:}
  rm -f "$T/a.elf"
  "$BIN" "$ROOT/tests/r219/$name.kru" "$T/a.elf" $opts >"$T/comp.out" 2>"$T/comp.err" || fail "compile $name/$mode: $(cat "$T/comp.err")"
  [ -x "$T/a.elf" ] || fail "missing ELF $name/$mode"
  checks=$((checks+2))
  set +e
  if [ "$name" = roundtrip ]; then printf ABCD | "$T/a.elf" >"$T/stdout" 2>"$T/stderr"; else "$T/a.elf" >"$T/stdout" 2>"$T/stderr"; fi
  rc=$?
  set -e
  [ "$rc" -eq "$expected" ] || fail "runtime $name/$mode $rc != $expected"
  [ ! -s "$T/stdout" ] || fail "unexpected stdout from $name/$mode"
  if [ "$bytes" = - ]; then [ ! -s "$T/stderr" ] || fail "unexpected stderr $name/$mode"; else [ "$(cat "$T/stderr")" = "$bytes" ] || fail "incorrect transfer $name/$mode"; fi
  checks=$((checks+3))
 done
 for name in raw_bad_fd_type raw_bad_buffer_type raw_bad_count_type raw_bad_output_type raw_bad_imm raw_bad_uninitialized; do
  rm -f "$T/bad.elf"
  if "$BIN" "$ROOT/tests/r219/$name.raw" "$T/bad.elf" $opts >"$T/out" 2>"$T/err"; then fail "accepted invalid typed packet $name/$mode"; fi
  [ ! -e "$T/bad.elf" ] || fail "published rejected packet $name/$mode"
  checks=$((checks+2))
 done
 rm -f "$T/raw.elf"
 "$BIN" "$ROOT/tests/r219/raw_valid_fd.raw" "$T/raw.elf" $opts || fail "valid raw packet/$mode"
 set +e
 "$T/raw.elf" >"$T/stdout" 2>"$T/stderr"
 rc=$?
 set -e
 [ "$rc" -eq 85 ] || fail "raw packet exit $rc instead of 85/$mode"
 checks=$((checks+2))
 # Fail closed for source-level type mismatches (not just malformed raw IR).
 for expr in 'readfd64(4,0,1)' 'writefd64(4,1,1)' 'readfd64(b,float64(0),1)' 'writefd64(b,2,float64(3))' 'readfd64(b,0,-1,0)'; do
  printf 'fn main()->i32 {own b:buffer=buf64(8); let n:i64=%s; ret 0;}\n' "$expr" >"$T/reject.kru"
  rm -f "$T/reject.elf"
  if "$BIN" "$T/reject.kru" "$T/reject.elf" $opts >"$T/out" 2>"$T/err"; then fail "accepted invalid source '$expr'/$mode"; fi
  [ ! -e "$T/reject.elf" ] || fail "published invalid source '$expr'/$mode"
  checks=$((checks+2))
 done
done
# Verify real native syscall instructions and baseline compatibility.
"$BIN" "$ROOT/tests/r219/roundtrip.kru" "$T/native.elf" --baseline || fail 'baseline FD compile'
dd if="$T/native.elf" of="$T/native.code" bs=1 skip=256 2>/dev/null
objdump -D -b binary -m i386:x86-64 -M intel "$T/native.code" >"$T/native.asm"
[ "$(grep -c 'syscall' "$T/native.asm")" -ge 2 ] || fail 'generated code missing syscalls'
if grep -Eqi '^[[:space:]]*[[:xdigit:]]+:[[:space:]]+([[:xdigit:]]{2}[[:space:]]+)+(v[a-z0-9]+|lzcnt|tzcnt|popcnt)([[:space:]]|$)' "$T/native.asm"; then fail 'non-baseline instruction in fd output'; fi
checks=$((checks+2))
# First-party user-facing CLI (rather than standalone wide compiler) must
# support BOTH R218 syscalls and R219 checked FD I/O through pinned fallback.
"$ROOT/kru" version | grep -Eq "R219|R2[2-9][0-9]" || fail 'CLI version pin stale'
"$ROOT/kru" help | grep -q readfd64 || fail 'CLI help lacks checked FD I/O'
checks=$((checks+2))
for cmd in build unified-build; do
 rm -f "$T/cli.elf"
 "$ROOT/kru" "$cmd" "$ROOT/tests/r218/linux_syscall6.kru" "$T/cli.elf" >/dev/null || fail "$cmd rejected R218 syscall"
 set +e; "$T/cli.elf"; rc=$?; set -e
 [ "$rc" -eq 83 ] || fail "$cmd produced syscall ELF with exit $rc"
 checks=$((checks+2))
done
for cmd in check unified-check; do
 "$ROOT/kru" "$cmd" "$ROOT/tests/r218/linux_syscall6.kru" >/dev/null || fail "$cmd rejected R218 syscall"
 "$ROOT/kru" "$cmd" "$ROOT/tests/r219/roundtrip.kru" >/dev/null || fail "$cmd rejected R219 FD operation"
 checks=$((checks+2))
done
# Invalid functions must NEVER become accepted just by enabling fallback.
printf 'fn main()->i32 { let x:i64=unresolved_name(1); ret 0; }\n' >"$T/invalid.kru"
for cmd in check unified-check build unified-build; do
 rm -f "$T/invalid.elf"
 if "$ROOT/kru" "$cmd" "$T/invalid.kru" "$T/invalid.elf" >"$T/out" 2>"$T/err"; then fail "$cmd accepted invalid name"; fi
 [ ! -e "$T/invalid.elf" ] || fail "$cmd published ELF on invalid name"
 checks=$((checks+2))
done
printf 'R219 checked FD ABI, optimizer effects, ownership and driver fallback: %s checks passed\n' "$checks"
