#!/bin/sh
# R218: SSE2 typed sqrt, XMM producer reuse, native Linux syscall ABI,
# strict pre/post Machine verification, four ISA/debug modes and CLI.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R218_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ printf 'R218 FAIL: %s\n' "$*" >&2; exit 1; }
for mode in opt debug baseline combined; do
  opts=''
  case "$mode" in debug) opts=--debug;; baseline) opts=--baseline;; combined) opts='--debug --baseline';; esac
  for pair in linux_syscall0:81 linux_syscall1:82 linux_syscall6:83 linux_syscall_side_effects:84 linux_syscall_fwd:85 linux_syscall_loop:86 sqrt_exact:87 sqrt_rounding:88 chain_fp:89 chain_legacy:90 linux_ownership_mix:91 linux_defer_mix:92; do
    name=${pair%:*}; expected=${pair#*:}
    rm -f "$T/out.elf"
    "$BIN" "$ROOT/tests/r218/$name.kru" "$T/out.elf" $opts >"$T/comp.out" 2>"$T/comp.err" || fail "compile $name/$mode: $(cat "$T/comp.err")"
    [ -x "$T/out.elf" ] || fail "missing executable $name/$mode"
    n=$((n+2))
    set +e
    (ulimit -v 65536; "$T/out.elf" >"$T/stdout" 2>"$T/stderr")
    got=$?
    set -e
    [ "$got" -eq "$expected" ] || fail "$name/$mode returned $got, wanted $expected; $(cat "$T/stderr")"
    [ ! -s "$T/stdout" ] && [ ! -s "$T/stderr" ] || fail "unexpected output $name/$mode"
    n=$((n+3))
  done
  rm -f "$T/raw.elf"
  "$BIN" "$ROOT/tests/r218/valid_unused_syscall.raw" "$T/raw.elf" $opts || fail "valid raw packet $mode"
  set +e
  "$T/raw.elf"
  got=$?
  set -e
  [ "$got" -eq 93 ] || fail "valid raw returned $got, expected 93 ($mode)"
  dd if="$T/raw.elf" of="$T/raw.code" bs=1 skip=256 2>/dev/null
  objdump -D -M intel -b binary -m i386:x86-64 "$T/raw.code" > "$T/raw.asm"
  # Startup/termination syscall plus the otherwise-unused getpid syscall.
  [ "$(grep -c -E '[[:space:]]syscall([[:space:]]|$)' "$T/raw.asm")" -ge 2 ] || fail "optimizer deleted effectful syscall ($mode)"
  n=$((n+3))
  # Regression for a previously UNSOUND R187 RAX peephole at a floating-
  # point branch target: the skipped predecessor never wrote RAX/XMM0.
  rm -f "$T/branch.elf"
  "$BIN" "$ROOT/tests/r218/valid_xmm_branch_target.raw" "$T/branch.elf" $opts || fail "XMM branch-target packet $mode"
  set +e
  "$T/branch.elf"
  got=$?
  set -e
  [ "$got" -eq 95 ] || fail "wrong result at float CFG join ($mode): $got, expected 95"
  n=$((n+3))
  rm -f "$T/compat.elf"
  "$BIN" "$ROOT/tests/r218/valid_r217_cfg_peephole.raw" "$T/compat.elf" $opts || fail "R217-compatible CFG fixture $mode"
  set +e
  "$T/compat.elf" </dev/null
  got=$?
  set -e
  [ "$got" -eq 95 ] || fail "old R187 false RAX reuse at CFG join ($mode): $got, expected 95"
  n=$((n+3))
  for raw in "$ROOT"/tests/r218/invalid_syscall_*.raw; do
    rm -f "$T/invalid.elf"
    if "$BIN" "$raw" "$T/invalid.elf" $opts >"$T/out" 2>"$T/err"; then
      fail "accepted malformed raw packet ${raw##*/} ($mode)"
    fi
    [ ! -e "$T/invalid.elf" ] || fail "published invalid packet ELF ($mode)"
    n=$((n+2))
  done
  for expr in 'linux_syscall()' 'linux_syscall(39,1,2,3,4,5,6,7)' 'linux_syscall(float64(39))' 'linux_syscall(39,float64(1))' 'sqrt64(12)' 'sqrt64()' 'sqrt64(float64(9),float64(9))'; do
    printf 'fn main()->i32 {let x:i64=%s; ret 0;}\n' "$expr" >"$T/invalid.kru"
    rm -f "$T/invalid.elf"
    if "$BIN" "$T/invalid.kru" "$T/invalid.elf" $opts >"$T/out" 2>"$T/err"; then
      fail "accepted invalid source '$expr' ($mode)"
    fi
    [ ! -e "$T/invalid.elf" ] || fail "published invalid source output ($mode)"
    n=$((n+2))
  done
  # sqrt accepts f64, not an implicit raw-bit integer or owned buffer.
  printf 'fn main()->i32 {own b:buffer=buf64(32); let x:f64=sqrt64(b); ret 0;}\n' >"$T/invalid.kru"
  if "$BIN" "$T/invalid.kru" "$T/invalid.elf" $opts >"$T/out" 2>&1; then fail "accepted buffer sqrt ($mode)"; fi
  [ ! -e "$T/invalid.elf" ] || fail "published buffer sqrt ELF ($mode)"
  n=$((n+2))
  # Owned buffer handles are opaque revocable tokens, NOT kernel addresses.
  printf 'fn main()->i32 {own b:buffer=buf64(64); let x:i64=linux_syscall(39,b); ret 0;}\n' >"$T/invalid.kru"
  rm -f "$T/invalid.elf"
  if "$BIN" "$T/invalid.kru" "$T/invalid.elf" $opts >"$T/out" 2>&1; then fail "accepted buffer as syscall pointer ($mode)"; fi
  [ ! -e "$T/invalid.elf" ] || fail "published invalid buffer syscall ($mode)"
  n=$((n+2))
done
# Inspection of real native instructions and baseline guarantee.
"$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/fp.elf" --baseline || fail 'baseline fp compilation'
"$BIN" "$ROOT/tests/r218/linux_syscall6.kru" "$T/sys.elf" --baseline || fail 'baseline syscall compilation'
dd if="$T/fp.elf" of="$T/fp.code" bs=1 skip=256 2>/dev/null
dd if="$T/sys.elf" of="$T/sys.code" bs=1 skip=256 2>/dev/null
objdump -D -M intel -b binary -m i386:x86-64 "$T/fp.code" > "$T/fp.asm"
objdump -D -M intel -b binary -m i386:x86-64 "$T/sys.code" > "$T/sys.asm"
grep -q 'sqrtsd' "$T/fp.asm" || fail 'missing SSE2 sqrt instruction'
grep -q -E '[[:space:]]syscall([[:space:]]|$)' "$T/sys.asm" || fail 'missing hardware Linux syscall instruction'
if grep -Eqi '^[[:space:]]*[[:xdigit:]]+:[[:space:]]+([[:xdigit:]]{2}[[:space:]]+)+(v[a-z0-9]+|lzcnt|tzcnt|popcnt)([[:space:]]|$)' "$T/fp.asm" "$T/sys.asm"; then fail 'non-baseline ISA in generated program'; fi
n=$((n+5))
if readelf -SW "$T/fp.elf" | grep -q '\.debug_frame'; then fail 'debug frame leaked into normal ELF'; fi
n=$((n+1))
# CLI must dispatch updated compiler and correct SHA pin.
"$ROOT/kru" build "$ROOT/tests/r218/chain_fp.kru" "$T/cli.elf" || fail 'native CLI compile'
set +e
"$T/cli.elf"
got=$?
set -e
[ "$got" -eq 89 ] || fail "native CLI produced bad binary: $got"
"$ROOT/kru" wide-build "$ROOT/tests/r218/linux_syscall6.kru" "$T/cli_sys.elf" >/dev/null || fail 'native CLI wide-build rejected Linux syscall'
"$ROOT/kru" version | grep -Eq 'R21[89]|R2[2-9][0-9]' || fail 'native CLI version not updated'
"$ROOT/kru" help | grep -q linux_syscall || fail 'native CLI help missing syscall'
n=$((n+5))
printf 'R218 multi-track native F64/XMM/syscall/IR/CLI: %s checks passed\n' "$n"
