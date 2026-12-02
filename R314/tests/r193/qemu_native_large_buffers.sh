#!/bin/sh
# Optional cross-generation execution checks, compiler and output under QEMU.
# Runs only if qemu-x86_64 exists; does not silently certify missing models.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
QEMU=${QEMU_X86_64:-qemu-x86_64}
if ! command -v "$QEMU" >/dev/null 2>&1; then
 echo 'SKIP: qemu-x86_64 missing; emulated CPU compatibility unverified' >&2
 exit 77
fi
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(20);
 let f:i64=fillbuf64(a,48,20);
 let x:buffer=subbuf64(a,1,8);
 let y:buffer=subbuf64(a,4,8);
 let z:i32=set64(x,0,65);
 let c:i64=copybuf64(y,x,8);
 let r:i32=get64(a,4);
 if r!=65 {ret 31;}
 if buflen64(x)!=8 {ret 32;}
 let w:i64=writebuf64(a,8);
 ret 0;
}
KRU
for cpu in qemu64 Nehalem Westmere Opteron_G3 Haswell; do
 rm -f "$T/a.elf"
 "$QEMU" -cpu "$cpu" "$ROOT/kru-wide180" "$T/a.kru" "$T/a.elf"
 "$QEMU" -cpu "$cpu" "$T/a.elf" >"$T/out"
 printf '0A00A000' >"$T/want"
 cmp "$T/want" "$T/out" || { echo "mismatch: $cpu" >&2; exit 1; }
 echo "PASS: QEMU model $cpu"
done
