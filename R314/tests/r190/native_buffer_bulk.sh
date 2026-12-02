#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
compile() {
  rm -f "$T/a.elf"
  "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>"$T/err" || { cat "$T/err" >&2; echo 'unexpected compile failure' >&2; exit 1; }
}
run() {
  want=$1
  set +e
  "$T/a.elf" >"$T/out"
  got=$?
  set -e
  [ "$got" -eq "$want" ] || { echo "invalid status: $got != $want" >&2; exit 1; }
  N=$((N+1))
}
for i in 0 1 2 3 7 8 15 16 31 32 63 64 127 128 511 512 4095 4096 4097 8191 8192 32767 65535 65536 1048576; do
  cat > "$T/a.kru" <<KRU
fn main()->i32 {
  let a:buffer=buf($i);
  let b:buffer=buf($i);
  let n:i32=fillbuf(a,90,$i);
  let copied:i32=copybuf(b,a,n);
  if copied!=buflen(a) {ret 90;}
  let written:i32=writebuf(b,copied);
  if written!=copied {ret 91;}
  ret 0;
}
KRU
  compile
  run 0
  [ "$(wc -c < "$T/out")" -eq "$i" ] || { echo 'wrong output length' >&2; exit 1; }
  # Verify every output byte, not just a length or a checksum.
  tr -d 'Z' < "$T/out" > "$T/filtered"
  [ ! -s "$T/filtered" ] || { echo 'byte mismatch' >&2; exit 1; }
done
# Copy onto self and a small prefix: source/destination alias correctly.
cat > "$T/a.kru" <<'KRU'
fn main()->i32 {
  let a:buffer=buf(7);
  let x:i32=fillbuf(a,82,7);
  let y:i32=copybuf(a,a,7);
  ret get(a,0) + get(a,6) - 164;
}
KRU
compile
run 0
# Invalid byte, negative count, two distinct overflow sites.
for bad in 'fillbuf(a,256,2)' 'fillbuf(a,-1,2)' 'fillbuf(a,3,-1)' \
           'fillbuf(a,3,4)' 'copybuf(a,b,4)' 'copybuf(b,a,4)'; do
  case "$bad" in
    *'copybuf(a,b,4)'*) source=2; dest=3;;
    *'copybuf(b,a,4)'*) source=3; dest=2;;
    *) source=3; dest=2;;
  esac
  cat > "$T/a.kru" <<KRU
fn main()->i32 {
  let a:buffer=buf($dest); let b:buffer=buf($source);
  let ignored:i32=$bad;
  ret 0;
}
KRU
  compile
  run 101
done
# Wrong type signatures must never produce an executable.
for s in \
  'fn main()->i32 {let a:buffer=buf(2); ret copybuf(a,1,1);}' \
  'fn main()->i32 {let a:buffer=buf(2); ret fillbuf(1,1,1);}' \
  'fn main()->i32 {let a:buffer=buf(2); ret copybuf(a,a,a);}' \
  'fn main()->i32 {let a:buffer=buf(2); ret fillbuf(a,a,1);}' ; do
  printf '%s\n' "$s" > "$T/a.kru"
  rm -f "$T/a.elf"
  if "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>&1; then echo 'invalid source accepted' >&2; exit 1; fi
  [ ! -e "$T/a.elf" ] || { echo 'published invalid output' >&2; exit 1; }
  N=$((N+1))
done
printf 'R190 bulk buffer: %s checks passed\n' "$N"
