#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
if ! command -v qemu-x86_64 >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 is unavailable; emulation not verified' >&2
  exit 77
fi
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat >"$T/cpu.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf(10);
 let b:i32=fillbuf(a,88,10);
 let s:buffer=subbuf(a,0,8);
 let d:buffer=subbuf(a,2,8);
 s[0]=65; s[1]=66;
 let n:i32=copybuf(d,s,8);
 let w:i32=writebuf(a,10);
 ret 0;
}
KRU
for cpu in qemu64 Nehalem Westmere Opteron_G3 Haswell; do
  rm -f "$T/cpu.elf"
  qemu-x86_64 -cpu "$cpu" "$ROOT/kru-wide180" "$T/cpu.kru" "$T/cpu.elf"
  qemu-x86_64 -cpu "$cpu" "$T/cpu.elf" >"$T/out"
  [ "$(wc -c < "$T/out")" -eq 10 ] || exit 1
  printf 'ABABXXXXXX' >"$T/want"
  cmp "$T/out" "$T/want" || exit 1
  echo "PASS emulated $cpu"
done
