#!/bin/sh
# R186 native-only production frontend tests. All source paths compile with Kru's assembly compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
N=0
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
run_case() {
    label=$1 expected=$2
    "$WIDE" "$T/$label.kru" "$T/$label.elf" >"$T/log" 2>&1 || { cat "$T/log" >&2; echo "FAIL $label: compiler rejected valid source" >&2; exit 1; }
    set +e
    "$T/$label.elf" >/dev/null 2>&1
    got=$?
    set -e
    [ "$got" -eq "$expected" ] || { echo "FAIL $label: $got, expected $expected" >&2; exit 1; }
    N=$((N+1))
}
reject() {
    label=$1
    "$WIDE" "$T/$label.kru" "$T/$label.elf" >/dev/null 2>&1 && { echo "FAIL $label: accepted invalid source" >&2; exit 1; }
    [ ! -e "$T/$label.elf" ] || { echo "FAIL $label: leaked executable" >&2; exit 1; }
    N=$((N+1))
}
cat > "$T/full_signed.kru" <<'KRU'
fn high()->i64 { ret 9223372036854775807; }
fn low()->i64 { ret -9223372036854775808; }
fn main()->i32 {
 let a:i64 = high(); let b:i64 = low(); var result := 0;
 if a >= b { result += 1; }
 if b <= a { result += 2; }
 if a != b { result += 4; }
 if a < b { result += 8; }
 if b > a { result += 16; }
 if a == b { result += 32; }
 if a + b == -1 { result += 64; }
 ret result;
}
KRU
run_case full_signed 71
cat > "$T/full_unsigned.kru" <<'KRU'
fn main()->i32 {
 let a:u64 = 18446744073709551615;
 let b:u64 = 9223372036854775808;
 var x:=0;
 if a > b { x+=1; }
 if b < a { x+=2; }
 if a >= b { x+=4; }
 if b <= a { x+=8; }
 if a != b { x+=16; }
 if a + 1 == 0 { x+=32; }
 ret x;
}
KRU
run_case full_unsigned 63
cat > "$T/narrow_boundaries.kru" <<'KRU'
fn main()->i32 {
 let a:i32 = -2147483648;
 let b:u32 = 4294967295;
 var count:=0;
 if a == a { count+=1; }
 if b == b { count+=2; }
 ret count;
}
KRU
run_case narrow_boundaries 3
cat > "$T/unsigned32_order.kru" <<'KRU'
fn f(x:u32)->u32 { ret x; }
fn main()->i32 {
 let a:u32 = f(4294967295);
 let b:u32 = f(2);
 var x:=0;
 if a > b { x+=1; }
 if b < a { x+=2; }
 if b <= a { x+=4; }
 if a >= b { x+=8; }
 if a < b { x+=16; }
 if a == b { x+=32; }
 ret x;
}
KRU
run_case unsigned32_order 15
cat > "$T/elseif.kru" <<'KRU'
fn callee(x:i32)->i32 { var z:=0; if x==1 { z=10; } else if x==2 { z=20; } else if x==3 { z=30; } else { z=40; } ret z; }
fn main()->i32 { ret callee(1)+callee(2)+callee(3)+callee(4); }
KRU
run_case elseif 100
cat > "$T/elseif_loop.kru" <<'KRU'
fn main()->i32 {
 var total:=0;
 for i in 0..10 {
   if i < 3 { total+=1; }
   else if i <= 6 { total+=2; }
   else if i != 8 { total+=3; }
   else { total+=4; }
 }
 ret total;
}
KRU
run_case elseif_loop 21
# Compare truth tables for all two-argument relations on three orderings.
for pair in '2:5' '5:2' '5:5'; do
    a=${pair%:*} b=${pair#*:}
    for op in '==' '!=' '<' '<=' '>' '>='; do
        expected=0
        case "$op" in
            '==') [ "$a" -eq "$b" ] && expected=1 || : ;;
            '!=') [ "$a" -ne "$b" ] && expected=1 || : ;;
            '<')  [ "$a" -lt "$b" ] && expected=1 || : ;;
            '<=') [ "$a" -le "$b" ] && expected=1 || : ;;
            '>')  [ "$a" -gt "$b" ] && expected=1 || : ;;
            '>=') [ "$a" -ge "$b" ] && expected=1 || : ;;
        esac
        label="cmp_${a}_${b}_${N}"
        printf 'fn main()->i32 { let a:= %s; let b:= %s; var result:=0; if a %s b { result=1; } ret result; }\n' "$a" "$b" "$op" >"$T/$label.kru"
        run_case "$label" "$expected"
    done
done
# 32-bit and 64-bit magnitude overflows must be rejected, not truncated.
cat > "$T/overflow_i32.kru" <<'KRU'
fn main()->i32 { ret 2147483648; }
KRU
reject overflow_i32
cat > "$T/overflow_u32.kru" <<'KRU'
fn main()->u32 { ret 4294967296; }
KRU
reject overflow_u32
cat > "$T/overflow_i64.kru" <<'KRU'
fn main()->i64 { ret 9223372036854775808; }
KRU
reject overflow_i64
cat > "$T/overflow_i64_negative.kru" <<'KRU'
fn main()->i64 { ret -9223372036854775809; }
KRU
reject overflow_i64_negative
cat > "$T/overflow_u64.kru" <<'KRU'
fn main()->u64 { ret 18446744073709551616; }
KRU
reject overflow_u64
cat > "$T/overflow_lex.kru" <<'KRU'
fn main()->u64 { ret 999999999999999999999999999999999999999; }
KRU
reject overflow_lex
# Branch, literal and function-call stress with a dynamic helper.
cat > "$T/large_interprocedural.kru" <<'KRU'
fn helper(z:i64)->i32 { let a:i64=9223372036854775807; if a >= z { ret 33; } ret 0; }
fn main()->i32 { var s:=0; for i in 0..5 { if i != 2 { s+=helper(4294967296); } else { s+=1; } } ret s; }
KRU
run_case large_interprocedural 133
printf 'R186 native wide source: %s checks passed\n' "$N"
