#!/bin/sh
# R188, freestanding assembly compiler only. No Python/C/LLVM oracle needed.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
compile_run() {
  label=$1 expected=$2
  "$WIDE" "$T/$label.kru" "$T/$label.elf" >"$T/log" 2>&1 || { cat "$T/log" >&2; echo "FAIL: compile $label" >&2; exit 1; }
  set +e
  "$T/$label.elf" >/dev/null
  got=$?
  set -e
  [ "$got" -eq "$expected" ] || { echo "FAIL: $label: $got != $expected" >&2; exit 1; }
  N=$((N+1))
}
reject() {
  label=$1
  if "$WIDE" "$T/$label.kru" "$T/$label.elf" >/dev/null 2>&1; then
    echo "FAIL: accepted invalid $label" >&2; exit 1
  fi
  [ ! -e "$T/$label.elf" ] || { echo "FAIL: published invalid $label" >&2; exit 1; }
  N=$((N+1))
}
cat >"$T/combined.kru" <<'KRU'
fn addu8(a:u8,b:u8)->u8 {ret a+b;}
fn subi8(a:i8,b:i8)->i8 {ret a-b;}
fn adu16(a:u16,b:u16)->u16 {ret a+b;}
fn si16(a:i16,b:i16)->i16 {ret a-b;}
fn main()->i32 {
 let a:u8=255; let b:u8=1;
 let c:u16=65535; let d:u16=1;
 let e:i8=-128; let f:i8=127;
 let g:i16=-32768; let h:i16=32767;
 var n:=0;
 if addu8(a,b)==0 {n+=1;}
 if adu16(c,d)==0 {n+=2;}
 if subi8(e,1)==127 {n+=4;}
 if si16(g,1)==32767 {n+=8;}
 if e<f {n+=16;}
 if g<h {n+=32;}
 if c>30000 {n+=64;}
 if a>200 {n+=128;}
 ret n;
}
KRU
compile_run combined 255
cat >"$T/call16.kru" <<'KRU'
fn fold(a:u8,b:u16,c:i8,d:i16,e:u8,f:u16,g:i8,h:i16,i:u8,j:u16,k:i8,l:i16,m:u8,n:u16,o:i8,p:i16)->u16 {
 let a1:u16=b+f; let a2:u16=j+n; ret a1+a2;
}
fn main()->i32 {
 let a:u16=3;
 if fold(1,a,2,4,5,a,6,7,8,a,9,10,11,a,12,13)==12 {ret 17;}
 ret 0;
}
KRU
compile_run call16 17
cat >"$T/mutable.kru" <<'KRU'
fn main()->i32 {
 var x:u8=0; var y:i8=-2; var z:u16=65534; var w:i16=-32768;
 for i in 0..4 { x+=100; y+=1; z+=1; w+=1; }
 var n:=0;
 if x==144 {n+=1;}
 if y==2 {n+=2;}
 if z==2 {n+=4;}
 if w==-32764 {n+=8;}
 ret n;
}
KRU
compile_run mutable 15
cat >"$T/narrow_shift.kru" <<'KRU'
fn check(x:u8,n:u8)->u8 {ret x>>n;}
fn main()->i32 {let x:u8=128; let k:u8=7; if check(x,k)==1 {ret 27;} ret 0;}
KRU
compile_run narrow_shift 27
cat >"$T/signed_shift.kru" <<'KRU'
fn check(x:i8,n:i8)->i8 {ret x>>n;}
fn main()->i32 {let x:i8=-128; let k:i8=7; if check(x,k)==-1 {ret 39;} ret 0;}
KRU
compile_run signed_shift 39
cat >"$T/shl_wrap.kru" <<'KRU'
fn main()->i32 { let x:u8=128; let n:u8=1; if x<<n==0 {ret 41;} ret 0; }
KRU
compile_run shl_wrap 41
cat >"$T/div_narrow.kru" <<'KRU'
fn first(a:u8,b:u8)->u8 {ret a/b;}
fn second(a:u16,b:u16)->u16 {ret a%b;}
fn third(a:i8,b:i8)->i8 {ret a/b;}
fn fourth(a:i16,b:i16)->i16 {ret a%b;}
fn main()->i32 {
 let a:u8=250; let b:u8=3; let c:u16=65535; let d:u16=9;
 let e:i8=-127; let f:i8=3; let g:i16=-32767; let h:i16=10;
 var n:=0;
 if first(a,b)==83 {n+=1;}
 if second(c,d)==6 {n+=2;}
 if third(e,f)==-42 {n+=4;}
 if fourth(g,h)==-7 {n+=8;}
 ret n;
}
KRU
compile_run div_narrow 15
# Width-specific checked shift counts and signed MIN/-1 must trap even though
# the underlying x86 operation uses 32-bit host registers.
for bits in u8 i8; do
  cat > "$T/${bits}_badshift.kru" <<KRU
fn main()->i32 { let x:$bits=4; let n:$bits=8; let y:$bits=x<<n; if y==0 {ret 1;} ret 0; }
KRU
  compile_run "${bits}_badshift" 101
done
for bits in u16 i16; do
  cat > "$T/${bits}_badshift.kru" <<KRU
fn main()->i32 { let x:$bits=4; let n:$bits=16; let y:$bits=x>>n; if y==0 {ret 1;} ret 0; }
KRU
  compile_run "${bits}_badshift" 101
done
for op in '/' '%'; do
  cat > "$T/signed_trap_$N.kru" <<KRU
fn main()->i32 {let x:i8=-128; let n:i8=-1; let y:i8=x $op n; if y==0 {ret 1;} ret 0;}
KRU
  compile_run "signed_trap_$N" 101
done
cat >"$T/i16_overflow.kru" <<'KRU'
fn main()->i32 {let x:i16=-32768; let n:i16=-1; let y:i16=x/n; if y==0 {ret 1;} ret 0;}
KRU
compile_run i16_overflow 101
for spec in 'u8 256' 'u16 65536' 'i8 128' 'i16 32768' 'i8 -129' 'i16 -32769' 'u8 -1'; do
  set -- $spec
  cat > "$T/range_$N.kru" <<KRU
fn main()->i32 {let x:$1=$2; ret 0;}
KRU
  reject "range_$N"
done
cat >"$T/mismatch.kru" <<'KRU'
fn f(x:u8)->u8 {ret x;}
fn main()->i32 {let x:u16=7; f(x); ret 0;}
KRU
reject mismatch
# A source-level stdin reader makes freestanding Kru a real streaming program.
# Verify binary bytes, EOF, read order, and the optimizer's side-effect rule.
cat >"$T/echo.kru" <<'KRU'
fn main()->i32 {
 var ch:=getc();
 while ch>=0 {putc(ch); ch=getc();}
 ret 0;
}
KRU
"$WIDE" "$T/echo.kru" "$T/echo.elf"
printf 'A\000\377Kru\n' > "$T/binary.in"
"$T/echo.elf" < "$T/binary.in" > "$T/binary.out"
cmp "$T/binary.in" "$T/binary.out"
N=$((N+1))
cat > "$T/eof.kru" <<'KRU'
fn main()->i32 {if getc()==-1 {ret 45;} ret 0;}
KRU
"$WIDE" "$T/eof.kru" "$T/eof.elf"
set +e
"$T/eof.elf" </dev/null
got=$?
set -e
[ "$got" -eq 45 ] || { echo 'FAIL: stdin EOF' >&2; exit 1; }
N=$((N+1))
cat > "$T/ordered.kru" <<'KRU'
fn main()->i32 {let ignored:=getc(); let kept:=getc(); putc(kept); ret 0;}
KRU
"$WIDE" "$T/ordered.kru" "$T/ordered.elf"
printf 'AB' | "$T/ordered.elf" > "$T/ordered.out"
printf B > "$T/ordered.want"
cmp "$T/ordered.out" "$T/ordered.want"
N=$((N+1))
cat >"$T/getc_bad_arity.kru" <<'KRU'
fn main()->i32 {let a:=getc(1); ret 0;}
KRU
reject getc_bad_arity
cat >"$T/getc_bad_type.kru" <<'KRU'
fn main()->i32 {let a:u8=getc(); ret 0;}
KRU
reject getc_bad_type
# Combine the new types with the real wide-source capacity expansion. This
# cannot be made to pass by folding an all-constant expression tree: the body
# contains hundreds of mutable updates executed on a loop backedge.
{
  printf 'fn main()->i32 {var x:u8=5; for i in 0..4 {\n'
  j=0
  while [ "$j" -lt 300 ]; do printf 'x+=1;\n'; j=$((j+1)); done
  printf '} if x==181 {ret 29;} ret 0;}\n'
} > "$T/wide_narrow.kru"
compile_run wide_narrow 29
# Independent shell oracle: full-input arithmetic passes through runtime
# parameters so the optimizer cannot replace the whole calculation.
i=0
while [ "$i" -lt 60 ]; do
  a=$(( (i*73+19) % 256 ))
  b=$(( (i*37+23) % 256 ))
  result=$(( (a+b) % 256 ))
  cat >"$T/oracle_$i.kru" <<KRU
fn calc(a:u8,b:u8)->u8 {ret a+b;}
fn main()->i32 {let a:u8=$a;let b:u8=$b;let want:u8=$result; if calc(a,b)==want {ret 1;} ret 0;}
KRU
  compile_run "oracle_$i" 1
  i=$((i+1))
done
printf 'R188 native narrow integer and I/O: %s checks passed\n' "$N"
