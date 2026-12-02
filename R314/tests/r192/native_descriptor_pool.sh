#!/bin/sh
# R192 native descriptor slab stress; no Python, C, LLVM or external runtime.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
for limit in 0 1 255 256 257 511 512 513 8193 20000; do
 cat > "$T/a.kru" <<KRU
fn churn(a:buffer,n:i32)->i32 {
 for i in 0..n {
  let v:buffer=subbuf(a,i%64,1);
  v[0]=i%256;
 }
 ret 0;
}
fn main()->i32 {
 let a:buffer=buf(64);
 let old:buffer=subbuf(a,13,20);
 let old2:buffer=subbuf(old,4,4);
 old[0]=99;
 old2[0]=77;
 let r:i32=churn(a,$limit);
 if r!=0 {ret 21;}
 let end:buffer=subbuf(old,20,0);
 if buflen(end)!=0 {ret 22;}
 old[0]=45;
 if a[13]!=45 {ret 23;}
 old2[0]=65;
 if a[17]!=65 {ret 24;}
 let end2:buffer=subbuf(end,0,0);
 if buflen(end2)!=0 {ret 25;}
 ret 0;
}
KRU
 "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null
 set +e
 "$T/a.elf" >/dev/null
 got=$?
 set -e
 [ "$got" -eq 0 ] || { echo "pool churn failed at $limit: $got" >&2; exit 1; }
 N=$((N+1))
 rm "$T/a.elf"
done
# Multiple callee levels must preserve the implicit r12/r13 slab cursors.
cat > "$T/a.kru" <<'KRU'
fn leaf(a:buffer, i:i32)->i32 {
 let v:buffer=subbuf(a,i%64,1);
 v[0]=i%256;
 ret v[0];
}
fn middle(a:buffer,n:i32)->i32 {
 var r:i32=0;
 for i in 0..n { r=leaf(a,i); }
 ret r;
}
fn main()->i32 {
 let a:buffer=buf(64);
 let before:buffer=subbuf(a,7,1);
 let r:i32=middle(a,4099);
 if r!=2 {ret 31;}
 before[0]=42;
 if a[7]!=42 {ret 32;}
 ret 0;
}
KRU
"$WIDE" "$T/a.kru" "$T/a.elf"
set +e
"$T/a.elf" >/dev/null
got=$?
set -e
[ "$got" -eq 0 ] || { echo "cross-function slab state failed: $got" >&2; exit 1; }
N=$((N+1))
printf 'R192 native pooled-descriptor tests: %s passed\n' "$N"
