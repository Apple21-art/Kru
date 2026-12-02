#!/bin/sh
# R191 direct native compiler/ELF tests. No Python/C/LLVM/runtime required.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
compile() { rm -f "$T/a.elf"; "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>"$T/err" || { cat "$T/err" >&2; exit 1; }; N=$((N+1)); }
run() { wanted=$1; set +e; "$T/a.elf" >"$T/out"; got=$?; set -e; [ "$got" -eq "$wanted" ] || { echo "wrong exit: $got wanted $wanted" >&2; exit 1; }; N=$((N+1)); }
assert_output() { printf %s "$1" >"$T/want"; cmp "$T/out" "$T/want" || exit 1; N=$((N+1)); }
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf(16);
 let n:i32=fillbuf(a,65,16);
 let b:buffer=subbuf(a,4,8);
 b[0]=66; b[7]=90;
 if buflen(b)!=8 {ret 21;}
 if a[4]!=66 {ret 22;}
 if a[11]!=90 {ret 23;}
 if b[2]!=65 {ret 24;}
 let w:i32=writebuf(b,8);
 if w!=8 {ret 25;}
 ret 0;
}
KRU
compile; run 0; assert_output 'BAAAAAAZ'
# Both directions of overlapping copy and fully coincident copies.
for direction in forward backward same; do
 case "$direction" in
 forward) p='let src:buffer=subbuf(a,0,8); let dst:buffer=subbuf(a,2,8);'; expect='0101234567';;
 backward) p='let src:buffer=subbuf(a,2,8); let dst:buffer=subbuf(a,0,8);'; expect='2345678989';;
 same) p='let src:buffer=subbuf(a,1,8); let dst:buffer=subbuf(a,1,8);'; expect='0123456789';;
 esac
 cat > "$T/a.kru" <<KRU
fn main()->i32 {
 let a:buffer=buf(10);
 a[0]=48; a[1]=49; a[2]=50; a[3]=51; a[4]=52;
 a[5]=53; a[6]=54; a[7]=55; a[8]=56; a[9]=57;
 $p
 let n:i32=copybuf(dst,src,8);
 let w:i32=writebuf(a,10);
 ret 0;
}
KRU
 compile; run 0; assert_output "$expect"
done
# Nested views, nonzero offsets, zero-length end views, two-way aliasing.
cat >"$T/a.kru" <<'KRU'
fn touch(v:buffer)->i32 { v[1]=88; ret buflen(v); }
fn main()->i32 {
 let a:buffer=buf(12);
 let x:i32=fillbuf(a,65,12);
 let v:buffer=subbuf(a,3,6);
 let w:buffer=subbuf(v,2,3);
 if touch(w)!=3 {ret 20;}
 if a[6]!=88 {ret 21;}
 let e:buffer=subbuf(w,3,0);
 if buflen(e)!=0 {ret 22;}
 if writebuf(e,0)!=0 {ret 23;}
 let r:i32=writebuf(w,3);
 ret 0;
}
KRU
compile; run 0; assert_output 'AXA'
# Full-capacity boundary: index last byte, length one, optional zero end.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf(1048576);
 let b:buffer=subbuf(a,1048575,1);
 b[0]=81;
 if a[1048575]!=81 {ret 8;}
 let z:buffer=subbuf(a,1048576,0);
 if buflen(z)!=0 {ret 9;}
 ret 0;
}
KRU
compile; run 0
# Binary stdin into a slice must update precisely the selected backing region.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf(8);
 let n:i32=fillbuf(a,88,8);
 let b:buffer=subbuf(a,2,4);
 let r:i32=readbuf(b,4);
 if r!=4 {ret 31;}
 let w:i32=writebuf(a,8);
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
printf 'XXa\000ZbXX' >"$T/want"
cmp "$T/out" "$T/want" || exit 1
N=$((N+2))
# Out-of-range start/length and poisoned nested accesses trap with 101.
for code in \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,9,0);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,-1,0);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,4,5);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,0,-1);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,2147483647,1);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,4,4); let v:i32=b[4];' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,4,4); b[4]=0;' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,3,2); let c:buffer=subbuf(b,1,2);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,4,4); let w:i32=writebuf(b,5);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,4,4); let w:i32=fillbuf(b,90,5);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,4,4); let w:i32=copybuf(a,b,5);'; do
 printf 'fn main()->i32 { %s ret 0; }\n' "$code" >"$T/a.kru"
 compile; run 101
done
# Errors in type signatures must reject without publishing any executable.
for code in \
 'let a:buffer=buf(8); let b:buffer=subbuf(7,0,1);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,a,1);' \
 'let a:buffer=buf(8); let b:buffer=subbuf(a,0,a);' \
 'let a:buffer=buf(8); let b:i32=subbuf(a,0,1);' \
 'let a:buffer=buf(8); let x:i32=buflen(subbuf(a,0,1)) + 3;'; do
 printf 'fn main()->i32 { %s ret 0; }\n' "$code" >"$T/a.kru"
 rm -f "$T/a.elf"
 if "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>&1; then
   # The final expression is a valid nested expression; reject only others.
   case "$code" in *'buflen(subbuf'*) [ -x "$T/a.elf" ] || exit 1; "$T/a.elf" >/dev/null; [ "$?" -eq 0 ] || exit 1;;
   *) echo 'invalid source accepted' >&2; exit 1;; esac
 else
   case "$code" in *'buflen(subbuf'*) echo 'valid nested expression rejected' >&2; exit 1;; esac
   [ ! -e "$T/a.elf" ] || exit 1
 fi
 N=$((N+1))
done
printf 'R191 native zero-copy slices: %s checks passed\n' "$N"
