#!/bin/sh
# Verify freestanding parser-location diagnostics on line boundaries.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
reject_near() {
  wanted_line=$1
  cat > "$T/src.kru"
  rm -f "$T/a.elf"
  if "$WIDE" "$T/src.kru" "$T/a.elf" >"$T/out" 2>"$T/err"; then
    echo 'invalid source was accepted' >&2; exit 1
  fi
  [ ! -e "$T/a.elf" ] || { echo 'invalid program was published' >&2; exit 1; }
  grep -F "source near line $wanted_line, column " "$T/err" >/dev/null || {
    cat "$T/err" >&2; echo "expected source line $wanted_line" >&2; exit 1;
  }
  N=$((N+1))
}
reject_near 3 <<'KRU'
fn main()->i32 {
 let a:i32=2;
 let b:i32=unknown;
 ret a;
}
KRU
reject_near 1 <<'KRU'
fn main() -> no_type {ret 0;}
KRU
reject_near 4 <<'KRU'
fn main()->i32 {
 // ignored
 let a:i32=123;
 let b:buffer=buf(unknown);
 ret a;
}
KRU

printf "R192 source diagnostic tests: %s passed\n" "$N"
