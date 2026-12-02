#!/bin/sh
# R193 independent native x86-64 buffer64 regression suite.
# Production compilation is entirely freestanding; this test uses POSIX sh.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
compile() {
 rm -f "$T/a.elf"
 "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>"$T/err" || {
  echo "unexpected compile failure:" >&2; cat "$T/err" >&2; exit 1;
 }
 N=$((N+1))
}
run() {
 expected=$1
 set +e
 "$T/a.elf" >"$T/out" 2>"$T/stderr"
 code=$?
 set -e
 [ "$code" -eq "$expected" ] || { echo "exit $code, wanted $expected for:" >&2; cat "$T/a.kru" >&2; exit 1; }
 N=$((N+1))
}
check_output() {
 printf %s "$1" >"$T/want"
 cmp "$T/want" "$T/out" || { echo "output mismatch" >&2; exit 1; }
 N=$((N+1))
}
cat >"$T/a.kru" <<'KRU'
fn worker(a:buffer)->i64 {
 let v:buffer=subbuf64(a,3,6);
 let b:i32=set64(v,0,65);
 let c:i32=set64(v,5,90);
 let r:i64=fillbuf64(subbuf64(a,10,4),66,4);
 ret buflen64(v)+r;
}
fn main()->i32 {
 let a:buffer=buf64(20);
 let fill:i64=fillbuf64(a,48,20);
 let n:i64=worker(a);
 if n!=10 {ret 21;}
 if get64(a,3)!=65 {ret 22;}
 if get64(a,8)!=90 {ret 23;}
 let q:i64=writebuf64(subbuf64(a,3,6),6);
 if q!=6 {ret 24;}
 ret 0;
}
KRU
compile; run 0; check_output 'A0000Z'
# New large API, cross-page boundaries, old buf(i32) no longer capped at 1MiB.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf(2097153);
 let b:buffer=buf64(4194319);
 let x:i32=set64(b,4194318,71);
 if get64(b,4194318)!=71 {ret 20;}
 if buflen(a)!=2097153 {ret 21;}
 let len:i64=buflen64(b);
 if len!=4194319 {ret 22;}
 let y:i32=set64(a,2097152,64);
 ret a[2097152];
}
KRU
compile; run 64
# Strings are not enough to assert overlap; generate actual byte sequences.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(10);
 let x:i64=fillbuf64(a,48,10);
 let e:i32=set64(a,0,65);
 let f:i32=set64(a,1,66);
 let src:buffer=subbuf64(a,0,8);
 let dst:buffer=subbuf64(a,2,8);
 let c:i64=copybuf64(dst,src,8);
 let w:i64=writebuf64(a,10);
 ret 0;
}
KRU
compile; run 0; check_output 'ABAB000000'
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(10);
 let x:i64=fillbuf64(a,48,10);
 let e:i32=set64(a,2,65);
 let f:i32=set64(a,3,66);
 let src:buffer=subbuf64(a,2,8);
 let dst:buffer=subbuf64(a,0,8);
 let c:i64=copybuf64(dst,src,8);
 let w:i64=writebuf64(a,10);
 ret 0;
}
KRU
compile; run 0; check_output 'AB00000000'
# 64-bit builtin values must work directly as comparison operands, not only
# after being stored in a local; wrong assignment tags remain rejected.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(10);
 if buflen64(a)!=10 {ret 11;}
 if fillbuf64(a,65,10)!=10 {ret 12;}
 if copybuf64(a,a,10)!=10 {ret 13;}
 if writebuf64(a,0)!=0 {ret 14;}
 ret 0;
}
KRU
compile; run 0
# Large-read bulk I/O into a nested view; read exactly four bytes, including NUL.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(10);
 let f:i64=fillbuf64(a,88,10);
 let b:buffer=subbuf64(a,3,4);
 let n:i64=readbuf64(b,4);
 if n!=4 {ret 11;}
 let m:i64=writebuf64(a,10);
 ret 0;
}
KRU
compile
printf 'a\000Zb' >"$T/input"
set +e
"$T/a.elf" <"$T/input" >"$T/out"
code=$?
set -e
[ "$code" -eq 0 ] || exit 1
printf 'XXXa\000ZbXXX' >"$T/want"
cmp "$T/want" "$T/out" || exit 1
N=$((N+2))
# Zero-length views and zero-count syscall should have no side effects.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(0);
 let v:buffer=subbuf64(a,0,0);
 let n:i64=buflen64(v);
 if n!=0 {ret 11;}
 let c:i64=fillbuf64(v,65,0);
 let d:i64=copybuf64(v,v,0);
 let e:i64=writebuf64(v,0);
 if c!=0 {ret 12;}
 if d!=0 {ret 13;}
 if e!=0 {ret 14;}
 ret 0;
}
KRU
compile; run 0
# A single incorrect check must be observable as a deterministic 101 trap.
for code in \
 'let a:buffer=buf64(-1);' \
 'let a:buffer=buf64(9223372036854775807);' \
 'let a:buffer=buf64(10); let y:i32=get64(a,-1);' \
 'let a:buffer=buf64(10); let y:i32=get64(a,10);' \
 'let a:buffer=buf64(10); let y:i32=set64(a,-1,65);' \
 'let a:buffer=buf64(10); let y:i32=set64(a,10,65);' \
 'let a:buffer=buf64(10); let y:i32=set64(a,0,256);' \
 'let a:buffer=buf64(10); let y:buffer=subbuf64(a,-1,1);' \
 'let a:buffer=buf64(10); let y:buffer=subbuf64(a,10,1);' \
 'let a:buffer=buf64(10); let y:buffer=subbuf64(a,1,-1);' \
 'let a:buffer=buf64(10); let y:i64=fillbuf64(a,65,-1);' \
 'let a:buffer=buf64(10); let y:i64=fillbuf64(a,256,1);' \
 'let a:buffer=buf64(10); let y:i64=copybuf64(a,a,-1);' \
 'let a:buffer=buf64(10); let y:i64=copybuf64(a,a,11);' \
 'let a:buffer=buf64(10); let y:i64=readbuf64(a,-1);' \
 'let a:buffer=buf64(10); let y:i64=writebuf64(a,11);'; do
 printf 'fn main()->i32 { %s ret 0; }\n' "$code" >"$T/a.kru"
 compile; run 101
done
# New operations must obey the typed frontend, never forging a buffer.
for code in \
 'let a:buffer=buf64(10); let x:i32=buflen64(a);' \
 'let a:buffer=buf64(10); let x:i64=buflen64(1);' \
 'let a:buffer=buf64(10); let x:i32=get64(1,0);' \
 'let a:buffer=buf64(10); let x:i32=get64(a,a);' \
 'let a:buffer=buf64(10); let x:i64=fillbuf64(a,a,1);' \
 'let a:buffer=buf64(10); let x:buffer=subbuf64(a,0,a);' \
 'let a:buffer=buf64(10); let x:i64=copybuf64(a,10,2);'; do
 printf 'fn main()->i32 { %s ret 0; }\n' "$code" >"$T/a.kru"
 rm -f "$T/a.elf"
 if "$WIDE" "$T/a.kru" "$T/a.elf" >"$T/out" 2>"$T/err"; then
  echo "invalid wide source accepted: $code" >&2; exit 1
 fi
 [ ! -e "$T/a.elf" ] || { echo "bad source published an executable" >&2; exit 1; }
 N=$((N+1))
done
# Check legacy signed-i32 behavior with a large buffer. This mapping is
# sparse: only the header/last page are accessed, not the whole extent.
if [ "${R193_BIGMAP:-0}" = 1 ]; then
 cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf64(5368709120);
 let x:i32=set64(a,5368709119,65);
 if get64(a,5368709119)!=65 {ret 11;}
 let b:buffer=subbuf64(a,5368709110,10);
 let z:i64=copybuf64(subbuf64(b,2,8),subbuf64(b,0,8),8);
 let w:i32=set64(b,9,70);
 if get64(a,5368709119)!=70 {ret 12;}
 ret 0;
}
KRU
 compile; run 0
 for code in \
   'let y:i32=a[-1];' \
   'a[-1]=65;' \
   'let y:buffer=subbuf(a,-1,1);' \
   'let y:buffer=subbuf(a,0,-1);' \
   'let y:i32=fillbuf(a,65,-1);' \
   'let y:i32=copybuf(a,a,-1);' \
   'let y:i32=writebuf(a,-1);' \
   'let y:i32=buflen(a);'; do
  printf 'fn main()->i32 { let a:buffer=buf64(5368709120); %s ret 0; }\n' "$code" >"$T/a.kru"
  compile; run 101
 done
fi
printf 'R193 native large-memory: %s checks passed (BIGMAP=%s)\n' "$N" "${R193_BIGMAP:-0}"
