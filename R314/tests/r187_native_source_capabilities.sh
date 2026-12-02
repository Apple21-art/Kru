#!/bin/sh
# R187 assembly-only production compiler verification. Uses POSIX shell,
# executable outputs and independent expected byte sequences / statuses.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
run() {
  label=$1 expected=$2
  "$ROOT/kru" fast-build "$T/$label.kru" "$T/$label.elf" >"$T/log" 2>&1 || { cat "$T/log" >&2; echo "FAIL: $label compile" >&2; exit 1; }
  set +e
  "$T/$label.elf" >"$T/$label.out"
  got=$?
  set -e
  [ "$got" -eq "$expected" ] || { echo "FAIL: $label exit $got != $expected" >&2; exit 1; }
  N=$((N+1))
}
reject() {
  label=$1
  if "$ROOT/kru" fast-build "$T/$label.kru" "$T/$label.elf" >"$T/log" 2>&1; then echo "FAIL: $label accepted" >&2; exit 1; fi
  [ ! -e "$T/$label.elf" ] || { echo "FAIL: $label created executable" >&2; exit 1; }
  N=$((N+1))
}
cat > "$T/hello.kru" <<'KRU'
fn main()->i32 { putc(72); putc(101); putc(108); putc(108); putc(111); putc(10); ret 0; }
KRU
run hello 0
printf 'Hello\n' > "$T/hello.expected"
cmp "$T/hello.expected" "$T/hello.out"
N=$((N+1))
cat > "$T/multifunction_io.kru" <<'KRU'
fn twice(c:i32)->i32 { putc(c); putc(c); ret 4; }
fn main()->i32 { var x:=0; for i in 0..3 { x += twice(48+i); } ret x; }
KRU
run multifunction_io 12
printf '001122' > "$T/multifunction_io.expected"
cmp "$T/multifunction_io.expected" "$T/multifunction_io.out"
N=$((N+1))
cat > "$T/boolean_logic.kru" <<'KRU'
fn flip(x:bool)->bool { ret !x; }
fn main()->i32 {
  let t:bool=true; let f:bool=false; var n:=0;
  if t && t {n+=1;}
  if t && f {n+=2;}
  if f && t {n+=4;}
  if f && f {n+=8;}
  if f || f {n+=16;}
  if f || t {n+=32;}
  if t || f {n+=64;}
  if t || t {n+=128;}
  if flip(f) && !flip(t) {n+=1;}
  ret n;
}
KRU
run boolean_logic 226
cat > "$T/short_circuit.kru" <<'KRU'
fn main()->i32 {
 var n:=0;
 if false && (1 / 0 == 0) { n+=1; }
 if true || (1 / 0 == 0) { n+=2; }
 if false || true && true { n+=4; }
 if !(false || (false && true)) {n+=8;}
 ret n;
}
KRU
run short_circuit 14
cat > "$T/trap_and.kru" <<'KRU'
fn main()->i32 { if true && ((1/0)==0) {return 4;} ret 0; }
KRU
# Use actual Kru return syntax.
sed -i 's/return 4;/ret 4;/' "$T/trap_and.kru"
run trap_and 101
cat > "$T/trap_or.kru" <<'KRU'
fn main()->i32 { if false || ((1/0)==0) {ret 4;} ret 0; }
KRU
run trap_or 101
cat > "$T/putc_range.kru" <<'KRU'
fn main()->i32 { putc(255); ret 0; }
KRU
run putc_range 0
printf '\377' > "$T/putc_range.expected"
cmp "$T/putc_range.expected" "$T/putc_range.out"
N=$((N+1))
cat > "$T/putc_over.kru" <<'KRU'
fn main()->i32 { putc(256); ret 0; }
KRU
run putc_over 101
[ ! -s "$T/putc_over.out" ]
N=$((N+1))
cat > "$T/putc_negative.kru" <<'KRU'
fn main()->i32 { putc(-1); ret 0; }
KRU
run putc_negative 101
[ ! -s "$T/putc_negative.out" ]
N=$((N+1))
cat > "$T/unsigned32.kru" <<'KRU'
fn calc(x:u32, y:u32)->u32 { ret x / y + (x % y) + (x >> y); }
fn main()->i32 {
 let a:u32 = 4294967295;
 let b:u32 = 31;
 var n:=0;
 if a/b == 138547332 { n+=1; }
 if a%b == 3 { n+=2; }
 if a>>b == 1 { n+=4; }
 if calc(a,b) == 138547336 { n+=8; }
 ret n;
}
KRU
run unsigned32 15
cat > "$T/u32_divzero.kru" <<'KRU'
fn main()->i32 {let a:u32=10; let b:u32=0; let c:u32=a/b; if c==0 {ret 1;} ret 0;}
KRU
run u32_divzero 101
cat > "$T/u32_badshift.kru" <<'KRU'
fn main()->i32 {let a:u32=33; let b:u32=32; let c:u32=a>>b; if c==0 {ret 1;} ret 0;}
KRU
run u32_badshift 101
cat > "$T/unknown_type.kru" <<'KRU'
fn main()->i32 { let x:unreal=7; ret x; }
KRU
reject unknown_type
cat > "$T/unknown_name.kru" <<'KRU'
fn main()->i32 { let x:=unknown; ret x; }
KRU
reject unknown_name
cat > "$T/invalid_putc_arg.kru" <<'KRU'
fn main()->i32 { let x:u64=123; putc(x); ret 0; }
KRU
reject invalid_putc_arg
# The retry is transactional: existing executable unchanged on a failed build.
printf 'KEEP' > "$T/keep.elf"
cp "$T/keep.elf" "$T/keep.expected"
if "$ROOT/kru" build "$T/unknown_name.kru" "$T/keep.elf" >"$T/log" 2>&1; then exit 1; fi
cmp "$T/keep.expected" "$T/keep.elf"
N=$((N+1))
# Non-fallback narrow builds must remain usable and the two output paths agree.
printf 'fn main()->i32 { var x:=10; for i in 0..8 {x+=i;} ret x; }\n' > "$T/narrow.kru"
"$ROOT/kru" build "$T/narrow.kru" "$T/narrow.a"
"$ROOT/kru" fast-build "$T/narrow.kru" "$T/narrow.b"
cmp "$T/narrow.a" "$T/narrow.b"
N=$((N+1))
# Static text is emitted as one syscall and one immutable data payload.
cat > "$T/static_text.kru" <<'KRU'
fn banner()->i32 { puts("Hello, Kru!\n{} /* not a comment */ // still text\n"); ret 4; }
fn main()->i32 { return banner(); }
KRU
sed -i 's/return banner()/ret banner()/' "$T/static_text.kru"
run static_text 4
printf 'Hello, Kru!\n{} /* not a comment */ // still text\n' > "$T/static_text.expected"
cmp "$T/static_text.expected" "$T/static_text.out"
N=$((N+1))
cat > "$T/escaped_text.kru" <<'KRU'
fn main()->i32 { puts("Tab\tQuote\" Slash\\ Zero\0Done\n"); ret 0; }
KRU
run escaped_text 0
printf 'Tab\tQuote" Slash\\ Zero\000Done\n' > "$T/escaped_text.expected"
cmp "$T/escaped_text.expected" "$T/escaped_text.out"
N=$((N+1))
cat > "$T/empty_text.kru" <<'KRU'
fn main()->i32 { puts(""); ret 0; }
KRU
run empty_text 0
[ ! -s "$T/empty_text.out" ]
N=$((N+1))
cat > "$T/mixed_output.kru" <<'KRU'
fn m()->i32 { puts("AB"); putc(67); puts("DE"); ret 0; }
fn main()->i32 { ret m(); }
KRU
run mixed_output 0
printf 'ABCDE' > "$T/mixed_output.expected"
cmp "$T/mixed_output.expected" "$T/mixed_output.out"
N=$((N+1))
cat > "$T/invalid_escape.kru" <<'KRU'
fn main()->i32 { puts("\q"); ret 0; }
KRU
reject invalid_escape
cat > "$T/invalid_unterminated.kru" <<'KRU'
fn main()->i32 { puts("unterminated); ret 0; }
KRU
reject invalid_unterminated
# Matching output with fewer emitted bytes than calling putc for each byte.
cat > "$T/repeated_putc.kru" <<'KRU'
fn main()->i32 {
 putc(72);putc(101);putc(108);putc(108);putc(111);putc(44);putc(32);putc(75);putc(114);putc(117);putc(33);putc(10);
 ret 0;
}
KRU
cat > "$T/one_puts.kru" <<'KRU'
fn main()->i32 { puts("Hello, Kru!\n"); ret 0; }
KRU
run repeated_putc 0
run one_puts 0
cmp "$T/repeated_putc.out" "$T/one_puts.out"
[ "$(wc -c < "$T/one_puts.elf")" -lt "$(wc -c < "$T/repeated_putc.elf")" ] || { echo 'FAIL: static puts bloated executable' >&2; exit 1; }
N=$((N+2))
printf 'R187 native source: %s checks passed\n' "$N"
