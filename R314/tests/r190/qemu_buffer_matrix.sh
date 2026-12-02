#!/bin/sh
# Optional CPU-generation compatibility test (requires QEMU user mode).
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
if ! command -v qemu-x86_64 >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 unavailable; no emulated compatibility claim' >&2
  exit 77
fi
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat > "$T/buf.kru" <<'KRU'
fn main()->i32 {
  let b:buffer=buf(23);
  let c:buffer=buf(23);
  let n:i32=fillbuf(b,88,23);
  let m:i32=copybuf(c,b,n);
  let wrote:i32=writebuf(c,m);
  if wrote!=23 {ret 91;}
  ret buflen(c);
}
KRU
for cpu in qemu64 Nehalem Westmere Opteron_G3 Haswell; do
  qemu-x86_64 -cpu "$cpu" "$ROOT/kru-wide180" "$T/buf.kru" "$T/test.elf"
  set +e
  qemu-x86_64 -cpu "$cpu" "$T/test.elf" > "$T/out"
  got=$?
  set -e
  [ "$got" -eq 23 ] || { echo "FAIL CPU $cpu: status $got" >&2; exit 1; }
  [ "$(wc -c < "$T/out")" -eq 23 ] || { echo "FAIL CPU $cpu: output length" >&2; exit 1; }
  tr -d 'X' < "$T/out" > "$T/wrong"
  [ ! -s "$T/wrong" ] || { echo "FAIL CPU $cpu: output bytes" >&2; exit 1; }
  echo "PASS emulated $cpu"
done
