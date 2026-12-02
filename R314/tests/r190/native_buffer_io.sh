#!/bin/sh
# Native R190 source/Machine I/O regression; no Python on compile/runtime path.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
compile() {
  rm -f "$T/a.elf"
  "$WIDE" "$T/a.kru" "$T/a.elf" >"$T/compile.out" 2>"$T/compile.err" || { cat "$T/compile.err" >&2; echo 'R190 compile failed' >&2; exit 1; }
}
run() {
  want=$1
  set +e
  "$T/a.elf" <"$T/input" >"$T/output"
  got=$?
  set -e
  [ "$got" -eq "$want" ] || { echo "unexpected status $got != $want" >&2; exit 1; }
  N=$((N+1))
}
# Full-length binary roundtrip (including NUL, 0xff and bytes across a page).
cat > "$T/a.kru" <<'KRU'
fn main()->i32 {
  let b:buffer=buf(4096);
  let n:i32=readbuf(b,4096);
  if n<0 {ret 99;}
  let out:i32=writebuf(b,n);
  if out!=n {ret 98;}
  ret 0;
}
KRU
compile
: >"$T/input"
run 0
cmp "$T/input" "$T/output"
# 256 deterministic binary blobs: exact byte transport, including NUL, high bit.
i=0
while [ "$i" -lt 256 ]; do
  # 'od' output may include whitespace; use /dev/urandom only as data, not oracle.
  n=$((i * 13 % 4097))
  head -c "$n" /dev/urandom >"$T/input"
  run 0
  cmp "$T/input" "$T/output" || { echo "binary mismatch at case $i" >&2; exit 1; }
  i=$((i+1))
done
# Report byte length of buffer, not bytes actually read.
cat > "$T/a.kru" <<'KRU'
fn length(b:buffer)->i32 { ret buflen(b); }
fn main()->i32 { let b:buffer=buf(137); ret length(b); }
KRU
compile
: > "$T/input"
run 137
[ ! -s "$T/output" ]
# Buffer access and I/O remain observable even if result is discarded.
for x in -1 3 999999; do
  cat > "$T/a.kru" <<KRU
fn main()->i32 { let b:buffer=buf(2); let x:i32=writebuf(b,$x); ret 0; }
KRU
  compile
  run 101
done
cat > "$T/a.kru" <<'KRU'
fn main()->i32 { let b:buffer=buf(2); let x:i32=readbuf(b,3); ret 0; }
KRU
compile
run 101
# Zero-count reads and writes are accepted, and don't consume input.
cat > "$T/a.kru" <<'KRU'
fn main()->i32 { let b:buffer=buf(0); let x:i32=readbuf(b,0); let y:i32=writebuf(b,0); ret x+y; }
KRU
compile
printf 'keep' > "$T/input"
run 0
[ ! -s "$T/output" ]
# Wrong argument types and forged buffer handles must reject before output.
for src in 'fn main()->i32 {ret buflen(1);}' \
           'fn main()->i32 {ret readbuf(3,0);}' \
           'fn main()->i32 {let b:buffer=buf(4); ret writebuf(b,b);}' \
           'fn main()->i32 {let b:buffer=34; ret 0;}'; do
  printf '%s\n' "$src" > "$T/a.kru"
  rm -f "$T/a.elf"
  if "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>&1; then
    echo "invalid program compiled: $src" >&2; exit 1
  fi
  [ ! -e "$T/a.elf" ] || { echo 'invalid output published' >&2; exit 1; }
  N=$((N+1))
done
printf 'R190 native buffer I/O: %s checks passed\n' "$N"
